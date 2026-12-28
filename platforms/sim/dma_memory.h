#ifndef DMA_MEMORY_H
#define DMA_MEMORY_H

#include "dma_alloc.h"

// Внутренний интерфейс модели для платформы и DPI-C.
uint32_t dma_memory_init(uint32_t entry_num);
void dma_memory_cancel_init(void);
uint32_t dma_memory_map(uint64_t cpu_addr, uint64_t dma_addr, uint32_t buf_size);
uint32_t dma_memory_unmap(uint64_t dma_addr);
uint32_t dma_memory_read(uint64_t dma_addr, uint8_t *data_ptr, uint32_t size);
uint32_t dma_memory_write(uint64_t dma_addr, const uint8_t *data_ptr, uint32_t size);

#endif // DMA_MEMORY_H
