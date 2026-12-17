`timescale 1ns/1ps

module tb_top;
    bit clk;
    bit reset = 1;
    dma_channels bus();
    sim_control control(clk, reset, bus);
    dummy_fpga fpga(clk, bus);

    always #5 clk = ~clk;
    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        repeat (2000) @(posedge clk);
        $fatal(1, "testbench watchdog");
    end

    // НОК(2, 3, 2) = 6. На шестом такте ожидаем три записи на одном фронте.
    initial begin
        wait (bus.state[0] == bus.BUSY);
        repeat (6) @(negedge clk);
        @(posedge clk);
        foreach (fpga.last_write[i]) begin
            if (fpga.last_write[i] !== $time - 5)
                $fatal(1, "missing concurrent write ch=%0d", i);
        end
        $display("CONCURRENT_WRITE t=%0t", $time - 5);
    end
endmodule
