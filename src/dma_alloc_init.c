#include <stdlib.h>

#include "dma_alloc_internal.h"

static bool ranges_overlap(uint64_t first_base, uint32_t first_size,
                           uint64_t second_base, uint32_t second_size) {
    if (first_base <= second_base) {
        return second_base - first_base < first_size;
    }
    return first_base - second_base < second_size;
}

static bool regions_valid(const dma_region_cfg_t *region_cfg_ptr, uint32_t region_num) {
    for (uint32_t region_ind = 0; region_ind < region_num; ++region_ind) {
        const dma_region_cfg_t *region_ptr = &region_cfg_ptr[region_ind];
        if (!dma_region_type_valid(region_ptr->region_type) || (region_ptr->size == 0U)) {
            return false;
        }
        // Последний байт может иметь адрес UINT64_MAX в любом из пространств.
        uint64_t last_offset = (uint64_t)region_ptr->size - 1U;
        if ((region_ptr->cpu_base > UINT64_MAX - last_offset) ||
            (region_ptr->dma_base > UINT64_MAX - last_offset)) {
            return false;
        }

        for (uint32_t prev_ind = 0; prev_ind < region_ind; ++prev_ind) {
            const dma_region_cfg_t *prev_ptr = &region_cfg_ptr[prev_ind];
            if (ranges_overlap(region_ptr->cpu_base, region_ptr->size,
                               prev_ptr->cpu_base, prev_ptr->size) ||
                ranges_overlap(region_ptr->dma_base, region_ptr->size,
                               prev_ptr->dma_base, prev_ptr->size)) {
                return false;
            }
        }
    }
    return true;
}

uint32_t dma_alloc_init(const dma_region_cfg_t *region_cfg_ptr,
                        uint32_t region_num, uint32_t metadata_num) {
    if (dma_alloc_state.regions_ptr != NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    if ((region_cfg_ptr == NULL) || (region_num == 0U)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    if (metadata_num < region_num) {
        return DMA_ALLOC_ERR_NO_METADATA;
    }
    if ((sizeof(dma_region_cfg_t) > SIZE_MAX / region_num) ||
        (sizeof(dma_node_t) > SIZE_MAX / metadata_num)) {
        return DMA_ALLOC_ERR_MEMORY;
    }
    if (!regions_valid(region_cfg_ptr, region_num)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }

    dma_region_cfg_t *regions_ptr = malloc(sizeof(*regions_ptr) * region_num);
    if (regions_ptr == NULL) {
        return DMA_ALLOC_ERR_MEMORY;
    }
    dma_node_t *nodes_ptr = malloc(sizeof(*nodes_ptr) * metadata_num);
    if (nodes_ptr == NULL) {
        free(regions_ptr);
        return DMA_ALLOC_ERR_MEMORY;
    }

    for (uint32_t region_ind = 0; region_ind < region_num; ++region_ind) {
        regions_ptr[region_ind] = region_cfg_ptr[region_ind];
        nodes_ptr[region_ind] = (dma_node_t){
            .prev_ind = DMA_NODE_NONE,
            .next_ind = DMA_NODE_NONE,
            .size = regions_ptr[region_ind].size
        };
    }

    uint32_t free_node_ind = DMA_NODE_NONE;
    for (uint32_t node_ind = region_num; node_ind < metadata_num; ++node_ind) {
        nodes_ptr[node_ind].next_ind = free_node_ind;
        free_node_ind = node_ind;
    }
    dma_alloc_state = (dma_alloc_state_t){
        .regions_ptr = regions_ptr,
        .nodes_ptr = nodes_ptr,
        .region_num = region_num,
        .free_node_ind = free_node_ind
    };
    return DMA_ALLOC_OK;
}
