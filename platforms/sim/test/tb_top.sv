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

    import memory_pkg::*;
    initial begin
        mem_bytes_t data;
        logic [63:0] addr;
        logic [127:0] word;
        int offset;
        wait (bus.state[0] == bus.BUSY);
        offset = 0;
        for (int n = 4; n <= 16; n *= 2) begin
            @(negedge clk);
            addr = bus.addr[0] + offset;
            if ($isunknown(addr))
                $fatal(1, "read unknown address");
            data = new[n];
            read_mem(addr, data);
            word = '0;
            foreach (data[i]) begin
                word[i*8 +: 8] = data[i];
                if (data[i] != offset + i)
                    $fatal(1, "read mismatch at %h", addr + i);
            end
            if (n == 4 && word[31:0] != 32'h03020100)
                $fatal(1, "unexpected byte order");
            foreach (data[i])
                word[i*8 +: 8] += 1;
            if ($isunknown({addr, word}))
                $fatal(1, "write unknown address or data");
            foreach (data[i])
                data[i] = word[i*8 +: 8];
            write_mem(addr, data);
            offset += n;
        end
        bus.state[0] = bus.DONE;
    end
endmodule
