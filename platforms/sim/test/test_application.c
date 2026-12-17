#include "application.h"
#include "dpi_control.h"
#include "test_check.h"

uint32_t application_main(void) {
    uint32_t state;
    CHECK(sim_dma_get_status(0, &state) == 0);
    CHECK(state == SIM_DMA_IDLE);
    CHECK(sim_dma_submit(0, UINT64_C(0x510000000), 4) == 0);
    CHECK(sim_dma_get_status(0, &state) == 0);
    CHECK(state == SIM_DMA_BUSY);
    CHECK(sim_wait_cycles(3) == 0);
    return 0;
}
