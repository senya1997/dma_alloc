#include <inttypes.h>
#include <stdio.h>

#include "dpi_control.h"
#include "sim_control.h"

uint32_t sim_dma_submit(uint32_t channel, uint64_t dma_addr, uint32_t size) {
    return (uint32_t)sv_dma_submit(channel, dma_addr, size);
}

uint32_t sim_dma_get_status(uint32_t channel, uint32_t *status) {
    if (status == NULL) {
        return 1;
    }
    return (uint32_t)sv_dma_get_status(channel, status);
}

uint32_t sim_wait_cycles(uint32_t cycles) {
    return (uint32_t)sv_wait_cycles(cycles);
}

uint32_t sim_dma_wait(uint32_t channel, uint32_t timeout_cycles) {
    for (uint32_t elapsed = 0; ; ++elapsed) {
        uint32_t status;
        if (sim_dma_get_status(channel, &status) != 0U) {
            return 1;
        }
        if (status == SIM_DMA_DONE) {
            return 0;
        }
        if (status != SIM_DMA_BUSY) {
            fprintf(stderr, "wait ch=%" PRIu32 " unexpected state=%" PRIu32 "\n",
                    channel, status);
            return 1;
        }
        if (elapsed == timeout_cycles) {
            fprintf(stderr, "wait ch=%" PRIu32 " timeout cycles=%" PRIu32 "\n",
                    channel, elapsed);
            return 1;
        }
        if (sim_wait_cycles(1) != 0U) {
            return 1;
        }
    }
}
