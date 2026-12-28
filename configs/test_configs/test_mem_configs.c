#include <stdio.h>
#include <stdlib.h>

#include "mem_configs.h"

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "Строка %d: %s\n", __LINE__, #condition); \
        return EXIT_FAILURE; \
    } \
} while (0)

int main(void) {
    CHECK(dma_region_num == 2);
    CHECK(dma_regions[0].region_type == DMA_PS_DDR);
    CHECK(dma_regions[1].region_type == DMA_PL_DDR);
    CHECK(dma_alloc_init(dma_regions, (uint8_t)dma_region_num, 4) == DMA_ALLOC_OK);

    const uint64_t cpu_last[] = { 0x7FFFFFFF, UINT64_C(0x57FFFFFFF) };
    const uint64_t dma_last[] = { 0x8FFFFFFF, UINT64_C(0x58FFFFFFF) };
    for (uint32_t region_ind = 0; region_ind < dma_region_num; ++region_ind) {
        uint8_t type = dma_regions[region_ind].region_type;
        uint64_t dma;
        uint64_t cpu;
        CHECK(dma_regions[region_ind].size == 0x80000000U);
        CHECK(dma_alloc(type, 0x7FFFFFFFU, 1, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK(cpu == cpu_last[region_ind] - 0x7FFFFFFFU);
        CHECK(dma == dma_last[region_ind] - 0x7FFFFFFFU);
        CHECK(dma_alloc(type, 1, 1, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK((cpu == cpu_last[region_ind]) && (dma == dma_last[region_ind]));
        CHECK(dma_alloc(type, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_NO_RANGE);
    }
    return EXIT_SUCCESS;
}
