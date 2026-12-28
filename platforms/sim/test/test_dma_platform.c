#include <errno.h>
#include <stdbool.h>
#include <sys/mman.h>
#include <sys/types.h>

#include "dma_alloc_platform.h"
#include "dma_memory.h"
#include "test_check.h"

// Подмена через --wrap только в этом тесте.
static bool fail_map;
static bool fail_unmap;

void *__real_mmap(void *addr_ptr, size_t size, int prot, int flags, int fd, off_t offset);
int __real_munmap(void *addr_ptr, size_t size);

void *__wrap_mmap(void *addr_ptr, size_t size, int prot, int flags, int fd, off_t offset) {
    if (fail_map) {
        errno = ENOMEM;
        return MAP_FAILED;
    }
    return __real_mmap(addr_ptr, size, prot, flags, fd, offset);
}

int __wrap_munmap(void *addr_ptr, size_t size) {
    if (fail_unmap) {
        errno = EINVAL;
        return -1;
    }
    return __real_munmap(addr_ptr, size);
}

int main(void) {
    dma_region_cfg_t cfg = { DMA_PS_DDR, 0, 0, 1 };
    uint64_t dma = 11;
    uint64_t cpu = 12;
    uint8_t *ptr;
    uint8_t byte;

    CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, &dma, &cpu) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_alloc_platform_init(&cfg, 1, 2) == DMA_ALLOC_ERR_ARGUMENT);
    cfg.size = 8;
    CHECK(dma_alloc_platform_init(&cfg, 256, 256) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc_platform_init(&cfg, 257, 257) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc_platform_init(&cfg, 1, 2) == DMA_ALLOC_OK);
    CHECK(dma_alloc_platform_init(&cfg, 1, 2) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, &dma, &dma) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, NULL, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_platform_calloc(DMA_PS_DDR, 6, 4, &dma, &cpu) == DMA_ALLOC_ERR_NO_RANGE);
    fail_map = true;
    CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, &dma, &cpu) == DMA_ALLOC_ERR_MEMORY);
    CHECK((dma == 11) && (cpu == 12));
    CHECK(dma_memory_read(4, &byte, 1) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    fail_map = false;

    for (unsigned int pass_ind = 0; pass_ind < 2; ++pass_ind) {
        CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK((dma == 4) && (cpu == 3));
        CHECK(dma_memory_read(3, &byte, 1) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
        CHECK(dma_get_host_ptr(cpu, 1, &ptr) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
        CHECK(dma_get_host_ptr(dma, 4, &ptr) == DMA_ALLOC_OK);
        CHECK(*ptr == 0);
        *ptr = 77;
        CHECK(dma_platform_free(dma + 1U) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
        fail_unmap = true;
        CHECK(dma_platform_free(dma) == DMA_ALLOC_ERR_MEMORY);
        fail_unmap = false;
        CHECK(dma_memory_read(dma, &byte, 1) == DMA_ALLOC_OK);
        CHECK(byte == 77);
        CHECK(dma_platform_calloc(DMA_PS_DDR, 4, 4, &dma, &cpu) == DMA_ALLOC_ERR_NO_RANGE);
        CHECK(dma_platform_free(dma) == DMA_ALLOC_OK);
        CHECK(dma_get_host_ptr(dma, 1, &ptr) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
        CHECK(dma_platform_free(dma) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    }
    return EXIT_SUCCESS;
}
