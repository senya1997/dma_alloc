`timescale 1ns / 1ps

module dma_axi_vip_tb;
    localparam time CLK_PERIOD = 10ns;
    // В axi_vip_if отсчёт 16 тактов сброса начинается после первого фронта ACLK.
    localparam int unsigned RESET_CYCLES = 1 + 16;
    localparam int unsigned TIMEOUT_CYCLES = 1000;

    localparam logic [31:0] CH0_S2MM_FIRST = 32'h0000_1000;
    localparam logic [31:0] CH0_S2MM_SECOND = 32'h0000_2040;
    localparam logic [31:0] CH1_S2MM = 32'h0000_3080;
    localparam logic [31:0] CH1_MM2S = 32'h0000_40c0;

    bit aclk;
    bit aresetn;

    dma_axi_vip_channel #(
        .CHANNEL_NAME("CH0"),
        .ENABLE_MM2S (1'b0)
    ) i_capture (
        .aclk_i(aclk),
        .aresetn_i(aresetn)
    );

    dma_axi_vip_channel #(
        .CHANNEL_NAME("CH1"),
        .ENABLE_MM2S (1'b1)
    ) i_duplex (
        .aclk_i(aclk),
        .aresetn_i(aresetn)
    );

    always begin
        #(CLK_PERIOD / 2) aclk = ~aclk;
    end

    initial begin
        repeat (TIMEOUT_CYCLES) @(posedge aclk);
        $fatal(1, "Тест AXI VIP не завершился за %0d тактов", TIMEOUT_CYCLES);
    end

    initial begin
        $timeformat(-9, 0, " ns", 0);
        i_capture.start();
        i_duplex.start();
        repeat (RESET_CYCLES) @(negedge aclk);
        aresetn = 1'b1;
        @(negedge aclk);

        // Один буфер на burst. На CH1 запись и чтение идут независимо.
        fork
            begin
                i_capture.s2mm(CH0_S2MM_FIRST, 4, 8'h00);
                i_capture.s2mm(CH0_S2MM_SECOND, 1, 8'h40);
            end
            i_duplex.s2mm(CH1_S2MM, 2, 8'h80);
            i_duplex.mm2s(CH1_MM2S, 3, 8'hc0);
        join

        $display("DMA_AXI_VIP_PASS");
        $finish;
    end
endmodule
