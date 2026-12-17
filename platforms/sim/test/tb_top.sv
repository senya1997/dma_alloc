`timescale 1ns/1ps

module tb_top;
    bit clk;
    bit reset = 1;
    dma_channels bus();
    sim_control control(clk, reset, bus);

    always #5 clk = ~clk;
    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        repeat (2000) @(posedge clk);
        $fatal(1, "testbench watchdog");
    end

    final begin
        if ($time != 55)
            $error("expected three cycles, time=%0t", $time);
    end
endmodule
