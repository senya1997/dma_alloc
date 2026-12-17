#include <stdio.h>
#include <stdlib.h>

#include "dma_alloc.h"

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "Строка %d: %s\n", __LINE__, #condition); \
        return EXIT_FAILURE; \
    } \
} while (0)

int main(void) {
    dma_region_cfg_t regions[] = {
        { .region_type = DMA_PS_DDR, .size = 15, .dma_base = 1, .cpu_base = 0 },
        { .region_type = DMA_PS_DDR, .size = 8, .dma_base = 64, .cpu_base = 32 },
        { .region_type = DMA_PL_DDR, .size = 1, .dma_base = UINT64_MAX, .cpu_base = UINT64_MAX }
    };
    uint64_t dma = 0;
    uint64_t cpu = 0;
    CHECK(dma_alloc_init(regions, 3, 5) == DMA_ALLOC_OK);
    regions[0].size = 0;
    regions[0].dma_base = 100;

    CHECK(dma_alloc(DMA_PS_DDR, 3, 4, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == 4) && (cpu == 3));
    CHECK(dma_free(1) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_free(5) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_alloc(DMA_PS_DDR, 2, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == 7) && (cpu == 6));

    // Первый подходящий блок требует разбиения. Пул уже пуст.
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_NO_METADATA);
    CHECK((dma == 7) && (cpu == 6));
    CHECK(dma_alloc(DMA_PS_DDR, 8, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == 64) && (cpu == 32));
    CHECK(dma_free(4) == DMA_ALLOC_OK);
    CHECK(dma_free(7) == DMA_ALLOC_OK);
    CHECK(dma_free(7) == DMA_ALLOC_ERR_UNKNOWN_ADDRESS);
    CHECK(dma_alloc(DMA_PS_DDR, 15, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == 1) && (cpu == 0));

    CHECK(dma_alloc(DMA_PL_DDR, 1, 2, &dma, &cpu) == DMA_ALLOC_ERR_NO_RANGE);
    CHECK((dma == 1) && (cpu == 0));
    CHECK(dma_alloc(DMA_PL_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == UINT64_MAX) && (cpu == UINT64_MAX));
    CHECK(dma_free(UINT64_MAX) == DMA_ALLOC_OK);
    CHECK(dma_free(1) == DMA_ALLOC_OK);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_OK);
    return EXIT_SUCCESS;
}
