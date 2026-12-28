#include "dma_alloc_platform.h"
#include "dma_memory.h"
#include "test_check.h"

int main(void) {
    uint8_t *ptr = NULL;
    uint8_t data[] = { 11, 12 };
    CHECK(dma_get_host_ptr(0, 1, &ptr) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_memory_read(0, data, 1) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_memory_map(0, 0, 1) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_memory_init(0) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_memory_init(2) == DMA_ALLOC_OK);
    CHECK(dma_memory_init(1) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_memory_map(UINT64_MAX, 0, 2) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_memory_map(0, UINT64_MAX, 2) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_memory_map(0, 4, 4) == DMA_ALLOC_OK);
    CHECK(dma_memory_map(3, 8, 1) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_memory_map(4, 7, 1) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_memory_map(4, 8, 1) == DMA_ALLOC_OK);
    CHECK(dma_memory_map(5, 9, 1) == DMA_ALLOC_ERR_NO_METADATA);
    CHECK(dma_get_host_ptr(4, 0, &ptr) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_get_host_ptr(4, 1, NULL) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_get_host_ptr(3, 1, &ptr) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(ptr == NULL);
    uint8_t *base_ptr;
    CHECK(dma_get_host_ptr(4, 4, &base_ptr) == DMA_ALLOC_OK);
    CHECK(dma_get_host_ptr(7, 1, &ptr) == DMA_ALLOC_OK);
    CHECK(ptr == base_ptr + 3);
    CHECK(*ptr == 0);
    *ptr = 42;
    CHECK(dma_memory_write(7, data, 2) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK(*ptr == 42);
    CHECK(dma_memory_read(7, data, 2) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK((data[0] == 11) && (data[1] == 12));
    CHECK(dma_memory_read(7, data, 1) == DMA_ALLOC_OK);
    CHECK(data[0] == 42);
    CHECK(dma_get_host_ptr(7, 2, &ptr) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK(ptr == base_ptr + 3);
    CHECK(dma_memory_write(7, data, 0) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_get_host_ptr(8, 1, &ptr) == DMA_ALLOC_OK);
    CHECK(*ptr == 0);
    CHECK(dma_memory_write(8, data, 1) == DMA_ALLOC_OK);
    CHECK(*ptr == 42);
    CHECK(dma_memory_unmap(5) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_memory_unmap(8) == DMA_ALLOC_OK);
    CHECK(dma_memory_read(8, data, 1) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_get_host_ptr(8, 1, &ptr) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_memory_unmap(4) == DMA_ALLOC_OK);
    CHECK(dma_memory_map(UINT64_MAX, UINT64_MAX, 1) == DMA_ALLOC_OK);
    CHECK(dma_get_host_ptr(UINT64_MAX, 1, &ptr) == DMA_ALLOC_OK);
    CHECK(dma_get_host_ptr(UINT64_MAX, 2, &ptr) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK(dma_memory_write(UINT64_MAX, data, 2) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK(dma_memory_read(UINT64_MAX, data, 1) == DMA_ALLOC_OK);
    CHECK(data[0] == 0);
    CHECK(dma_memory_unmap(UINT64_MAX) == DMA_ALLOC_OK);
    return EXIT_SUCCESS;
}
