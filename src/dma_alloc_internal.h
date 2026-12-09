#ifndef DMA_ALLOC_INTERNAL_H
#define DMA_ALLOC_INTERNAL_H

#include <stdbool.h>

#include "dma_alloc.h"

#define DMA_NODE_NONE UINT32_MAX

typedef struct {
    uint32_t prev_ind;
    uint32_t next_ind;
    uint32_t offset;
    uint32_t size;

    uint32_t buf_offset;
    uint32_t buf_size;  // Ноль обозначает свободный блок.
} dma_node_t;

typedef struct {
    dma_region_cfg_t *regions_ptr;
    dma_node_t *nodes_ptr;
    uint32_t region_num;
    uint32_t free_node_ind;
} dma_alloc_state_t;

extern dma_alloc_state_t dma_alloc_state;

static inline bool dma_region_type_valid(uint8_t region_type) {
    return (region_type == DMA_PS_DDR) || (region_type == DMA_PL_DDR);
}

#endif // DMA_ALLOC_INTERNAL_H
