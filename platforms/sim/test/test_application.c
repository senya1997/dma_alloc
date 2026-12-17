#include "application.h"
#include "dma_alloc_platform.h"
#include "dma_memory.h"
#include "dpi_control.h"
#include "mem_configs.h"
#include "test_check.h"

uint32_t application_main(void) {
    uint64_t dma;
    uint64_t cpu;
    uint8_t *ptr;
    CHECK(dma_alloc_platform_init(dma_regions, dma_region_num, 12) == DMA_ALLOC_OK);
    CHECK(dma_calloc(DMA_PL_DDR, 28, 4, &dma, &cpu) == DMA_ALLOC_OK);
    CHECK(dma_get_sim_ptr(cpu, 28, &ptr) == DMA_ALLOC_OK);
    for (uint8_t ind = 0; ind < 28; ++ind) {
        ptr[ind] = ind;
    }
    CHECK(sim_dma_submit(0, dma, 28) == 0);
    CHECK(sim_dma_wait(0, 3) == 0);
    for (uint8_t ind = 0; ind < 28; ++ind) {
        CHECK(ptr[ind] == ind + 1);
    }
    CHECK(dma_buffer_free(dma) == DMA_ALLOC_OK);
    return 0;
}
