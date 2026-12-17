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
    const uint64_t boundary = UINT64_C(1) << 32;
    dma_region_cfg_t regions[] = {
        { DMA_PS_DDR, boundary + 8U, 0, 1 },
        { DMA_PL_DDR, boundary, UINT64_MAX - UINT32_MAX, UINT64_MAX - UINT32_MAX }
    };
    dma_region_cfg_t invalid = { DMA_PS_DDR, UINT64_MAX, 2, 0 };
    CHECK(dma_alloc_init(&invalid, 1, 1) == DMA_ALLOC_ERR_ARGUMENT);
    invalid.cpu_base = 0;
    invalid.dma_base = 2;
    CHECK(dma_alloc_init(&invalid, 1, 1) == DMA_ALLOC_ERR_ARGUMENT);

    dma_region_cfg_t overlap[] = { regions[0], { DMA_PL_DDR, 1, boundary, boundary + 9U } };
    CHECK(dma_alloc_init(overlap, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    overlap[1].cpu_base = boundary + 8U;
    overlap[1].dma_base = boundary + 8U;
    CHECK(dma_alloc_init(overlap, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc_init(regions, 2, 4) == DMA_ALLOC_OK);

    uint64_t dma;
    uint64_t cpu;
    // Первый блок вместе с выравниванием занимает ровно 4 ГиБ.
    // Повторяем после слияния всех трёх блоков и возврата двух записей.
    for (unsigned int pass_ind = 0; pass_ind < 2; ++pass_ind) {
        CHECK(dma_alloc(DMA_PS_DDR, UINT32_MAX, 2, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK((dma == 2) && (cpu == 1));
        CHECK(dma_alloc(DMA_PS_DDR, 3, 1, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK((dma == boundary + 1U) && (cpu == boundary));
        CHECK(dma_alloc(DMA_PS_DDR, 5, 4, &dma, &cpu) == DMA_ALLOC_OK);
        CHECK((dma == boundary + 4U) && (cpu == boundary + 3U));
        CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_NO_RANGE);
        CHECK(dma_free(2) == DMA_ALLOC_OK);
        CHECK(dma_free(boundary + 4U) == DMA_ALLOC_OK);
        CHECK(dma_free(boundary + 1U) == DMA_ALLOC_OK);
    }

    CHECK(dma_alloc(DMA_PL_DDR, UINT32_MAX, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK(dma_alloc(DMA_PL_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == UINT64_MAX) && (cpu == UINT64_MAX));
    CHECK(dma_free(UINT64_MAX) == DMA_ALLOC_OK);
    CHECK(dma_free(regions[1].dma_base) == DMA_ALLOC_OK);
    return EXIT_SUCCESS;
}
