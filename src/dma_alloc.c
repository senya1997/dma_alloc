#include <assert.h>
#include <stddef.h>

#include "dma_alloc_internal.h"

// Первые region_num узлов — постоянные головы списков соответствующих регионов.
// При слиянии всегда остаётся левый узел.
dma_alloc_state_t dma_alloc_state;

static uint32_t split_block(uint32_t node_ind, uint32_t used_size) {
    dma_node_t *nodes_ptr = dma_alloc_state.nodes_ptr;
    dma_node_t *block_ptr = &nodes_ptr[node_ind];
    assert((used_size > 0U) && (used_size < block_ptr->size));

    uint32_t tail_ind = dma_alloc_state.free_node_ind;
    if (tail_ind == DMA_NODE_NONE) {
        return DMA_ALLOC_ERR_NO_METADATA;
    }

    dma_node_t *tail_ptr = &nodes_ptr[tail_ind];
    dma_alloc_state.free_node_ind = tail_ptr->next_ind;
    *tail_ptr = (dma_node_t){
        .prev_ind = node_ind,
        .next_ind = block_ptr->next_ind,
        .offset = block_ptr->offset + used_size,
        .size = block_ptr->size - used_size
    };
    if (tail_ptr->next_ind != DMA_NODE_NONE) {
        nodes_ptr[tail_ptr->next_ind].prev_ind = tail_ind;
    }
    block_ptr->next_ind = tail_ind;
    block_ptr->size = used_size;
    return DMA_ALLOC_OK;
}

uint32_t dma_alloc(uint8_t region_type, uint32_t buf_size, uint32_t dma_addr_align,
                   uint64_t *dma_ptr, uint64_t *cpu_ptr) {
    if (dma_alloc_state.regions_ptr == NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    if (!dma_region_type_valid(region_type) || (buf_size == 0U) ||
        (dma_addr_align == 0U) || ((dma_addr_align & (dma_addr_align - 1U)) != 0U) ||
        (dma_ptr == NULL) || (cpu_ptr == NULL) || (dma_ptr == cpu_ptr)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }

    bool region_found = false;
    for (uint32_t region_ind = 0; region_ind < dma_alloc_state.region_num; ++region_ind) {
        const dma_region_cfg_t *region_ptr = &dma_alloc_state.regions_ptr[region_ind];
        if (region_ptr->region_type != region_type) {
            continue;
        }
        region_found = true;

        for (uint32_t node_ind = region_ind; node_ind != DMA_NODE_NONE;
             node_ind = dma_alloc_state.nodes_ptr[node_ind].next_ind) {
            dma_node_t *block_ptr = &dma_alloc_state.nodes_ptr[node_ind];
            if (block_ptr->buf_size != 0U) {
                continue;
            }

            // Сначала проверяем вместимость в байтах: округление самого
            // адреса вверх могло бы переполниться у верхней границы uint64_t.
            uint64_t dma_start = region_ptr->dma_base + block_ptr->offset;
            uint32_t remainder = (uint32_t)(dma_start & (dma_addr_align - 1U));
            uint32_t padding = (remainder == 0U) ? 0U : dma_addr_align - remainder;
            uint64_t used_size = (uint64_t)padding + buf_size;
            if (used_size > block_ptr->size) {
                continue;
            }
            if (used_size < block_ptr->size) {
                uint32_t status = split_block(node_ind, (uint32_t)used_size);
                if (status != DMA_ALLOC_OK) {
                    return status;
                }
            }

            block_ptr->buf_offset = block_ptr->offset + padding;
            block_ptr->buf_size = buf_size;
            *dma_ptr = region_ptr->dma_base + block_ptr->buf_offset;
            *cpu_ptr = region_ptr->cpu_base + block_ptr->buf_offset;
            return DMA_ALLOC_OK;
        }
    }
    return region_found ? DMA_ALLOC_ERR_NO_RANGE : DMA_ALLOC_ERR_NO_REGION;
}

static void merge_right(uint32_t left_ind) {
    dma_node_t *nodes_ptr = dma_alloc_state.nodes_ptr;
    dma_node_t *left_ptr = &nodes_ptr[left_ind];
    uint32_t right_ind = left_ptr->next_ind;
    assert(right_ind != DMA_NODE_NONE);

    dma_node_t *right_ptr = &nodes_ptr[right_ind];
    assert((left_ptr->buf_size == 0U) && (right_ptr->buf_size == 0U));
    assert((uint64_t)left_ptr->offset + left_ptr->size == right_ptr->offset);

    left_ptr->size += right_ptr->size;
    left_ptr->next_ind = right_ptr->next_ind;
    if (left_ptr->next_ind != DMA_NODE_NONE) {
        nodes_ptr[left_ptr->next_ind].prev_ind = left_ind;
    }
    right_ptr->next_ind = dma_alloc_state.free_node_ind;
    dma_alloc_state.free_node_ind = right_ind;
}

uint32_t dma_free(uint64_t dma_addr) {
    if (dma_alloc_state.regions_ptr == NULL) {
        return DMA_ALLOC_ERR_STATE;
    }

    dma_node_t *nodes_ptr = dma_alloc_state.nodes_ptr;
    for (uint32_t region_ind = 0; region_ind < dma_alloc_state.region_num; ++region_ind) {
        const dma_region_cfg_t *region_ptr = &dma_alloc_state.regions_ptr[region_ind];
        if ((dma_addr < region_ptr->dma_base) ||
            (dma_addr - region_ptr->dma_base >= region_ptr->size)) {
            continue;
        }

        uint64_t offset = dma_addr - region_ptr->dma_base;
        for (uint32_t node_ind = region_ind; node_ind != DMA_NODE_NONE;
             node_ind = nodes_ptr[node_ind].next_ind) {
            dma_node_t *block_ptr = &nodes_ptr[node_ind];
            if ((block_ptr->buf_size == 0U) || (block_ptr->buf_offset != offset)) {
                continue;
            }

            block_ptr->buf_size = 0U;
            uint32_t next_ind = block_ptr->next_ind;
            if ((next_ind != DMA_NODE_NONE) && (nodes_ptr[next_ind].buf_size == 0U)) {
                merge_right(node_ind);
            }
            uint32_t prev_ind = block_ptr->prev_ind;
            if ((prev_ind != DMA_NODE_NONE) && (nodes_ptr[prev_ind].buf_size == 0U)) {
                merge_right(prev_ind);
            }
            return DMA_ALLOC_OK;
        }
        break;
    }
    return DMA_ALLOC_ERR_UNKNOWN_ADDRESS;
}
