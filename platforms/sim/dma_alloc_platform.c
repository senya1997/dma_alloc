#include <inttypes.h>
#include <stdio.h>

#include "dma_alloc_platform.h"
#include "dma_memory.h"

uint32_t dma_alloc_platform_init(const dma_region_cfg_t *region_cfg_ptr,
                                 uint32_t region_num, uint32_t metadata_num) {
    if ((region_cfg_ptr == NULL) || (region_num == 0U) || (region_num > UINT8_MAX)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    if (metadata_num < region_num) {
        return DMA_ALLOC_ERR_NO_METADATA;
    }

    uint32_t status = dma_memory_init(metadata_num);
    if (status != DMA_ALLOC_OK) {
        return status;
    }
    status = dma_alloc_init(region_cfg_ptr, (uint8_t)region_num, metadata_num);
    if (status != DMA_ALLOC_OK) {
        dma_memory_cancel_init();
    }
    return status;
}

static uint32_t release_range(uint64_t dma_addr) {
    if (dma_free(dma_addr) != DMA_ALLOC_OK) {
        fprintf(stderr, "dma_free DMA=0x%" PRIx64 " allocator/model mismatch\n", dma_addr);
        return DMA_ALLOC_ERR_STATE;
    }
    return DMA_ALLOC_OK;
}

uint32_t dma_platform_calloc(uint8_t region_type, uint32_t buf_size, uint32_t dma_addr_align,
                             uint64_t *dma_ptr, uint64_t *cpu_ptr) {
    if ((dma_ptr == NULL) || (cpu_ptr == NULL) || (dma_ptr == cpu_ptr)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }

    uint64_t dma;
    uint64_t cpu;
    uint32_t status = dma_alloc(region_type, buf_size, dma_addr_align, &dma, &cpu);
    if (status != DMA_ALLOC_OK) {
        return status;
    }
    status = dma_memory_map(cpu, dma, buf_size);
    if (status != DMA_ALLOC_OK) {
        fprintf(stderr, "dma_memory_map DMA=0x%" PRIx64 " CPU=0x%" PRIx64
                " size=%" PRIu32 " status=%" PRIu32 "\n", dma, cpu, buf_size, status);
        uint32_t rollback = release_range(dma);
        return (rollback == DMA_ALLOC_OK) ? status : rollback;
    }
    *dma_ptr = dma;
    *cpu_ptr = cpu;
    return DMA_ALLOC_OK;
}

uint32_t dma_platform_free(uint64_t dma_addr) {
    uint32_t status = dma_memory_unmap(dma_addr);
    if (status != DMA_ALLOC_OK) {
        fprintf(stderr, "dma_memory_unmap DMA=0x%" PRIx64 " status=%" PRIu32 "\n",
                dma_addr, status);
        return status;
    }
    return release_range(dma_addr);
}
