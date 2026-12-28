#ifndef SIM_CONTROL_H
#define SIM_CONTROL_H

#include <stdint.h>

// Прототипы задач DPI-C должны соответствовать импорту и экспорту в sim_control.sv.
int dpi_application(unsigned int *status);

int sv_dma_submit(unsigned int channel, uint64_t dma_addr, unsigned int size);
int sv_dma_get_status(unsigned int channel, unsigned int *status);
int sv_wait_cycles(unsigned int cycles);

#endif // SIM_CONTROL_H
