#include <stdbool.h>
#include <stdio.h>

#include "dma_dpi_memory.h"
#include "dma_memory.h"

static uint32_t transfer(uint64_t dma_addr, const svOpenArrayHandle data, bool write) {
    if ((data == NULL) || (svDimensions(data) != 1)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    int size = svSize(data, 1);
    uint8_t *bytes_ptr = svGetArrayPtr(data);
    // dma_mem_access_pkg передаёт динамический массив байтов с индексами от 0 до size-1.
    if ((size <= 0) || (svLeft(data, 1) != 0) || (svRight(data, 1) != size - 1) ||
        (svSizeOfArray(data) != size) || (bytes_ptr == NULL)) {
        fprintf(stderr, "DPI memory: expected contiguous byte array\n");
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    if (write) {
        return dma_memory_write(dma_addr, bytes_ptr, (uint32_t)size);
    }
    return dma_memory_read(dma_addr, bytes_ptr, (uint32_t)size);
}

unsigned int dpi_memory_read(uint64_t dma_addr, const svOpenArrayHandle data) {
    return transfer(dma_addr, data, false);
}

unsigned int dpi_memory_write(uint64_t dma_addr, const svOpenArrayHandle data) {
    return transfer(dma_addr, data, true);
}
