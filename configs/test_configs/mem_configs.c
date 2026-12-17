#include "mem_configs.h"

const dma_region_cfg_t dma_regions[] = {
    {
        .region_type = DMA_PS_DDR,
        .size = UINT64_C(0x80000000),
        .cpu_base = 0,
        .dma_base = UINT64_C(0x10000000)
    },
    {
        .region_type = DMA_PL_DDR,
        .size = UINT64_C(0x80000000),
        .cpu_base = UINT64_C(0x500000000),
        .dma_base = UINT64_C(0x510000000)
    }
};

const uint32_t dma_region_num = sizeof(dma_regions) / sizeof(dma_regions[0]);
