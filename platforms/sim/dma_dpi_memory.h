#ifndef DMA_DPI_MEMORY_H
#define DMA_DPI_MEMORY_H

#include <stdint.h>

#include "svdpi.h"

unsigned int dpi_memory_read(uint64_t dma_addr, const svOpenArrayHandle data);
unsigned int dpi_memory_write(uint64_t dma_addr, const svOpenArrayHandle data);

#endif // DMA_DPI_MEMORY_H
