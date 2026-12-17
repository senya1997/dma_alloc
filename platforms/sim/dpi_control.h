#ifndef DPI_CONTROL_H
#define DPI_CONTROL_H

#include <stdint.h>

typedef enum {
    SIM_DMA_IDLE,
    SIM_DMA_BUSY,
    SIM_DMA_DONE
} sim_dma_status_e;

uint32_t sim_dma_submit(uint32_t channel, uint64_t dma_addr, uint32_t size);
uint32_t sim_dma_get_status(uint32_t channel, uint32_t *status);
uint32_t sim_dma_wait(uint32_t channel, uint32_t timeout_cycles);
uint32_t sim_wait_cycles(uint32_t cycles);

#endif // DPI_CONTROL_H
