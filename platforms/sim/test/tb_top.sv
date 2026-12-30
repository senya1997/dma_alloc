`timescale 1ns / 1ps

module tb_top;
    localparam time CLK_PERIOD = 10ns;
    localparam int unsigned RESET_CYCLES = 2;
    localparam int unsigned TIMEOUT_CYCLES = 2000;
    // НОК(2, 3, 2) для CYCLES_PER_WORD задаёт первую одновременную запись.
    localparam int unsigned CONCURRENT_WRITE_CYCLE = 6;

    bit clk;
    bit reset;
    dma_channels_if channels_if ();

    sim_control i_application_control (
        .clk_i(clk),
        .reset_i(reset),
        .channels_if(channels_if)
    );

    dummy_fpga i_dma_engine (
        .clk_i(clk),
        .channels_if(channels_if)
    );

    always begin
        #(CLK_PERIOD / 2) clk = ~clk;
    end

    initial begin
        reset = 1'b1;
        repeat (RESET_CYCLES) @(negedge clk);
        reset = 1'b0;
        repeat (TIMEOUT_CYCLES) @(posedge clk);
        $fatal(1, "Тест DMA не завершился за %0d тактов", TIMEOUT_CYCLES);
    end

    initial begin
        wait (channels_if.state[0] == channels_if.BUSY);
        repeat (CONCURRENT_WRITE_CYCLE) @(negedge clk);
        @(posedge clk);
        foreach (i_dma_engine.last_write[i]) begin
            if (i_dma_engine.last_write[i] !== $time - CLK_PERIOD / 2) begin
                $fatal(1, "Нет одновременной записи DMA ch=%0d", i);
            end
        end
        $display("CONCURRENT_WRITE t=%0t", $time - CLK_PERIOD / 2);
    end
endmodule
