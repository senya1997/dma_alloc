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
    uint64_t dma = 10;
    uint64_t cpu = 20;
    dma_region_cfg_t cfg[] = {
        { .region_type = DMA_PS_DDR, .size = 1, .dma_base = 0, .cpu_base = 0 },
        { .region_type = DMA_PS_DDR, .size = 2, .dma_base = 1, .cpu_base = 1 }
    };
    CHECK(dma_free(0) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_STATE);
    CHECK(dma_alloc_init(NULL, 1, 2) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc_init(cfg, 0, 2) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc_init(cfg, 2, 1) == DMA_ALLOC_ERR_NO_METADATA);
    cfg[1].cpu_base = 0;
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    cfg[1].cpu_base = UINT64_MAX;
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    cfg[1].cpu_base = 1;
    cfg[1].dma_base = UINT64_MAX;
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    cfg[1].dma_base = 0;
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_ERR_ARGUMENT);
    cfg[1].dma_base = 1;
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_OK);
    CHECK(dma_alloc_init(cfg, 2, 2) == DMA_ALLOC_ERR_STATE);

    CHECK(dma_alloc(0, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PL_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_ERR_NO_REGION);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 3, &dma, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 0, &dma, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PS_DDR, 0, 1, &dma, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &dma) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, NULL, &cpu) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, NULL) == DMA_ALLOC_ERR_ARGUMENT);
    CHECK((dma == 10) && (cpu == 20));
    CHECK(dma_alloc(DMA_PS_DDR, 1, 1, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK((dma == 0) && (cpu == 0));
    CHECK(dma_free(0) == DMA_ALLOC_OK);
    return EXIT_SUCCESS;
}
