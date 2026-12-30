`include "channel_config_pkg.svh"

interface dma_channels_if;
    import channel_config_pkg::CHANNEL_COUNT;

    // Порядок значений совпадает с sim_dma_status_e в dpi_control.h.
    typedef enum int unsigned {
        IDLE,
        BUSY,
        DONE
    } state_e;

    state_e state[CHANNEL_COUNT];
    longint unsigned addr[CHANNEL_COUNT];
    int unsigned size[CHANNEL_COUNT];
endinterface
