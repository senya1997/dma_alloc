`include "channel_config_pkg.svh"

module sim_control
    import channel_config_pkg::CHANNEL_COUNT;
    import channel_config_pkg::CHANNEL_DATA_WIDTH;
(
    input bit clk_i,
    input bit reset_i,
    dma_channels_if channels_if
);
    import "DPI-C" context task dpi_application(output int unsigned status);
    export "DPI-C" task sv_dma_submit;
    export "DPI-C" task sv_dma_get_status;
    export "DPI-C" task sv_wait_cycles;

    task automatic sv_dma_submit(input int unsigned channel, input longint unsigned dma_addr, input int unsigned size);
        int unsigned data_width;

        if (channel >= CHANNEL_COUNT) begin
            $fatal(1, "Запуск DMA, неверный канал ch=%0d", channel);
        end
        data_width = CHANNEL_DATA_WIDTH[channel];
        if (data_width < 8 || !$onehot(data_width)) begin
            $fatal(1, "Запуск DMA ch=%0d, неверная ширина данных width=%0d", channel, data_width);
        end
        if (size == 0 || size % (data_width / 8) != 0) begin
            $fatal(1, "Запуск DMA ch=%0d, неверный размер size=%0d width=%0d DMA=0x%0h", channel, size,
                   data_width, dma_addr);
        end
        if (dma_addr > 64'hffff_ffff_ffff_ffff - (size - 1)) begin
            $fatal(1, "Запуск DMA ch=%0d, переполнение адреса DMA=0x%0h size=%0d", channel, dma_addr,
                   size);
        end
        if (channels_if.state[channel] == channels_if.BUSY) begin
            $fatal(1, "Запуск DMA ch=%0d, канал занят DMA=0x%0h size=%0d", channel, dma_addr, size);
        end
        channels_if.addr[channel]  = dma_addr;
        channels_if.size[channel]  = size;
        channels_if.state[channel] = channels_if.BUSY;
    endtask

    task automatic sv_dma_get_status(input int unsigned channel, output int unsigned status);
        if (channel >= CHANNEL_COUNT) begin
            $fatal(1, "Опрос DMA, неверный канал ch=%0d", channel);
        end
        status = channels_if.state[channel];
    endtask

    task automatic sv_wait_cycles(input int unsigned cycles);
        repeat (cycles) @(posedge clk_i);
    endtask

    initial begin
        int unsigned status;

        foreach (channels_if.state[i]) begin
            channels_if.state[i] = channels_if.IDLE;
        end
        @(negedge reset_i);
        @(posedge clk_i);
        dpi_application(status);
        if (status != 0) begin
            $fatal(1, "Ошибка application_main, status=%0d", status);
        end
        $display("DMA_SIM_PASS");
        $finish;
    end
endmodule
