#ifndef DMA_ALLOC_PLATFORM_H
#define DMA_ALLOC_PLATFORM_H

#include "dma_alloc.h"

uint32_t dma_alloc_platform_init(const dma_region_cfg_t *region_cfg_ptr,
                                 uint32_t region_num, uint32_t metadata_num);

// Буфер заполнен нулями. При ошибке выходные адреса не изменяются.
uint32_t dma_platform_calloc(uint8_t region_type, uint32_t buf_size, uint32_t dma_addr_align,
                             uint64_t *dma_ptr, uint64_t *cpu_ptr);

// Весь диапазон из access_size байт должен лежать в одном активном буфере.
// Указатель действителен до освобождения буфера. При ошибке *host_ptr не меняется.
uint32_t dma_get_host_ptr(uint64_t dma_addr, uint32_t access_size, uint8_t **host_ptr);

// Для буферов dma_platform_calloc нельзя вызывать dma_free напрямую.
uint32_t dma_platform_free(uint64_t dma_addr);

#endif // DMA_ALLOC_PLATFORM_H
