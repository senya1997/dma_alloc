`timescale 1ns/1ps

package channel_config;
    localparam int unsigned COUNT = 3;
    localparam int unsigned WIDTH[COUNT] = '{32, 128, 64};
    localparam int unsigned DELAY[COUNT] = '{2, 3, 2};
endpackage

interface dma_channels;
    import channel_config::*;
    typedef enum int unsigned {IDLE, BUSY, DONE} state_t;
    state_t state[COUNT];
    longint unsigned addr[COUNT];
    int unsigned size[COUNT];
endinterface

module sim_control(input bit clk, input bit reset, dma_channels bus);
    import channel_config::*;
    import "DPI-C" context task dpi_application(output int unsigned status);
    export "DPI-C" task sv_dma_submit;
    export "DPI-C" task sv_dma_get_status;
    export "DPI-C" task sv_wait_cycles;

    task automatic sv_dma_submit(input int unsigned channel,
                                 input longint unsigned dma_addr,
                                 input int unsigned size);
        int unsigned width;
        if (channel >= COUNT)
            $fatal(1, "submit ch=%0d invalid channel", channel);
        width = WIDTH[channel];
        if (width < 8 || (width & (width - 1)) != 0)
            $fatal(1, "submit ch=%0d invalid width=%0d", channel, width);
        if (size == 0 || size % (width / 8) != 0)
            $fatal(1, "submit ch=%0d invalid size=%0d width=%0d DMA=%h",
                   channel, size, width, dma_addr);
        if (dma_addr > 64'hffff_ffff_ffff_ffff - (size - 1))
            $fatal(1, "submit ch=%0d DMA overflow addr=%h size=%0d", channel, dma_addr, size);
        if (bus.state[channel] == bus.BUSY)
            $fatal(1, "submit ch=%0d busy DMA=%h size=%0d", channel, dma_addr, size);
        bus.addr[channel] = dma_addr;
        bus.size[channel] = size;
        bus.state[channel] = bus.BUSY;
    endtask

    task automatic sv_dma_get_status(input int unsigned channel, output int unsigned status);
        if (channel >= COUNT)
            $fatal(1, "get_status ch=%0d invalid channel", channel);
        status = bus.state[channel];
    endtask

    task automatic sv_wait_cycles(input int unsigned cycles);
        repeat (cycles) @(posedge clk);
    endtask

    initial begin
        int unsigned status;
        foreach (bus.state[i])
            bus.state[i] = bus.IDLE;
        @(negedge reset);
        @(posedge clk);
        dpi_application(status);
        if (status != 0)
            $fatal(1, "application_main failed status=%0d", status);
        $display("DMA_SIM_PASS");
        $finish;
    end
endmodule
