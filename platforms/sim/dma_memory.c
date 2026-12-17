#define _DEFAULT_SOURCE
#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#include "dma_memory.h"

typedef struct {
    uint64_t cpu_addr;
    uint64_t dma_addr;
    uint32_t buf_size;
    uint8_t *host_ptr;
} dma_memory_entry_t;

static dma_memory_entry_t *entries_ptr;
static uint32_t capacity;

uint32_t dma_memory_init(uint32_t entry_num) {
    if (entries_ptr != NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    if (entry_num == 0U) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    entries_ptr = calloc(entry_num, sizeof(*entries_ptr));
    if (entries_ptr == NULL) {
        perror("dma_memory_init calloc");
        return DMA_ALLOC_ERR_MEMORY;
    }
    capacity = entry_num;
    return DMA_ALLOC_OK;
}

// Только для отката инициализации до первого отображения.
void dma_memory_cancel_init(void) {
    for (uint32_t ind = 0; ind < capacity; ++ind) {
        assert(entries_ptr[ind].buf_size == 0U);
    }
    free(entries_ptr);
    entries_ptr = NULL;
    capacity = 0;
}

static bool overlaps(uint64_t a, uint32_t a_size, uint64_t b, uint32_t b_size) {
    return (a <= b) ? (b - a < a_size) : (a - b < b_size);
}

uint32_t dma_memory_map(uint64_t cpu_addr, uint64_t dma_addr, uint32_t buf_size) {
    if (entries_ptr == NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    if ((buf_size == 0U) || (cpu_addr > UINT64_MAX - (buf_size - 1U)) ||
        (dma_addr > UINT64_MAX - (buf_size - 1U))) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }

    dma_memory_entry_t *slot_ptr = NULL;
    for (uint32_t ind = 0; ind < capacity; ++ind) {
        dma_memory_entry_t *entry_ptr = &entries_ptr[ind];
        if (entry_ptr->buf_size == 0U) {
            slot_ptr = entry_ptr;
        } else if (overlaps(cpu_addr, buf_size, entry_ptr->cpu_addr, entry_ptr->buf_size) ||
                   overlaps(dma_addr, buf_size, entry_ptr->dma_addr, entry_ptr->buf_size)) {
            return DMA_ALLOC_ERR_ARGUMENT;
        }
    }
    if (slot_ptr == NULL) {
        return DMA_ALLOC_ERR_NO_METADATA;
    }

    uint8_t *host_ptr = mmap(NULL, buf_size, PROT_READ | PROT_WRITE,
                             MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (host_ptr == MAP_FAILED) {
        perror("dma_memory_map mmap");
        return DMA_ALLOC_ERR_MEMORY;
    }
    *slot_ptr = (dma_memory_entry_t){ cpu_addr, dma_addr, buf_size, host_ptr };
    return DMA_ALLOC_OK;
}

uint32_t dma_memory_unmap(uint64_t dma_addr) {
    if (entries_ptr == NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    for (uint32_t ind = 0; ind < capacity; ++ind) {
        dma_memory_entry_t *entry_ptr = &entries_ptr[ind];
        if ((entry_ptr->buf_size != 0U) && (entry_ptr->dma_addr == dma_addr)) {
            if (munmap(entry_ptr->host_ptr, entry_ptr->buf_size) != 0) {
                perror("dma_memory_unmap munmap");
                return DMA_ALLOC_ERR_MEMORY;
            }
            *entry_ptr = (dma_memory_entry_t){0};
            return DMA_ALLOC_OK;
        }
    }
    return DMA_ALLOC_ERR_UNKNOWN_ADDRESS;
}

static uint32_t resolve_range(const char *operation, bool cpu, uint64_t addr,
                              uint32_t size, uint8_t **host_ptr) {
    if (entries_ptr == NULL) {
        return DMA_ALLOC_ERR_STATE;
    }
    if ((size == 0U) || (host_ptr == NULL)) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }

    const char *space = cpu ? "CPU" : "DMA";
    for (uint32_t ind = 0; ind < capacity; ++ind) {
        const dma_memory_entry_t *entry_ptr = &entries_ptr[ind];
        uint64_t base = cpu ? entry_ptr->cpu_addr : entry_ptr->dma_addr;
        if ((entry_ptr->buf_size == 0U) || (addr < base)) {
            continue;
        }
        uint64_t offset = addr - base;
        if (offset >= entry_ptr->buf_size) {
            continue;
        }
        if (size > entry_ptr->buf_size - offset) {
            fprintf(stderr, "%s %s=0x%" PRIx64 " size=%" PRIu32
                    " exceeds buffer [0x%" PRIx64 ", 0x%" PRIx64 "]\n",
                    operation, space, addr, size, base, base + (entry_ptr->buf_size - 1U));
            return DMA_ALLOC_ERR_NO_RANGE;
        }
        *host_ptr = entry_ptr->host_ptr + offset;
        return DMA_ALLOC_OK;
    }
    fprintf(stderr, "%s %s=0x%" PRIx64 " size=%" PRIu32 " no active buffer\n",
            operation, space, addr, size);
    return DMA_ALLOC_ERR_UNKNOWN_ADDRESS;
}

uint32_t dma_memory_get_ptr(uint64_t cpu_addr, uint32_t access_size, uint8_t **host_ptr) {
    return resolve_range("get_ptr", true, cpu_addr, access_size, host_ptr);
}

uint32_t dma_get_sim_ptr(uint64_t cpu_addr, uint32_t access_size, uint8_t **sim_ptr) {
    return dma_memory_get_ptr(cpu_addr, access_size, sim_ptr);
}

uint32_t dma_memory_read(uint64_t dma_addr, uint8_t *data_ptr, uint32_t size) {
    if (data_ptr == NULL) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    uint8_t *host_ptr;
    uint32_t status = resolve_range("read", false, dma_addr, size, &host_ptr);
    if (status == DMA_ALLOC_OK) {
        memmove(data_ptr, host_ptr, size);
    }
    return status;
}

uint32_t dma_memory_write(uint64_t dma_addr, const uint8_t *data_ptr, uint32_t size) {
    if (data_ptr == NULL) {
        return DMA_ALLOC_ERR_ARGUMENT;
    }
    uint8_t *host_ptr;
    uint32_t status = resolve_range("write", false, dma_addr, size, &host_ptr);
    if (status == DMA_ALLOC_OK) {
        memmove(host_ptr, data_ptr, size);
    }
    return status;
}
