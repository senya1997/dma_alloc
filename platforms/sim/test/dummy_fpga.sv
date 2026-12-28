`timescale 1ns/1ps

module dummy_fpga(input bit clk, dma_channels bus);
    import channel_config::*;
    import dma_mem_access_pkg::*;

    time last_write[COUNT];

    for (genvar ch = 0; ch < COUNT; ++ch) begin : channel
        localparam int unsigned DATA_WIDTH = WIDTH[ch];
        localparam int unsigned BYTES = DATA_WIDTH / 8;
        mem_bytes_t data;
        logic [63:0] addr;
        logic [DATA_WIDTH-1:0] word;

        // C запускает и опрашивает каналы на положительном фронте.
        // Отрицательный фронт исключает гонку при переходе в DONE.
        initial begin
            data = new[BYTES];
            forever begin
                wait (bus.state[ch] == bus.BUSY);
                $display("START ch=%0d t=%0t DMA=%h size=%0d", ch, $time, bus.addr[ch], bus.size[ch]);
                for (int unsigned offset = 0; offset < bus.size[ch]; offset += BYTES) begin
                    repeat (DELAY[ch]) @(negedge clk);
                    addr = bus.addr[ch] + offset;
                    if (ch == 0 && $test$plusargs("addr_x"))
                        addr[0] = 1'bx;
                    if (ch == 0 && $test$plusargs("addr_z"))
                        addr[0] = 1'bz;
                    if ($isunknown(addr))
                        $fatal(1, "read ch=%0d unknown DMA=%h size=%0d", ch, addr, BYTES);
                    read_mem(addr, data);
                    foreach (data[i])
                        word[i*8 +: 8] = data[i];
                    for (int i = 0; i < BYTES; ++i) begin
                        if (word[i*8 +: 8] !== 8'(ch * 37 + offset + i + (offset + i) / 256))
                            $fatal(1, "read ch=%0d mismatch DMA=%h byte=%0d", ch, addr, i);
                    end
                    word = ~word;
                    if (ch == 0 && $test$plusargs("data_x"))
                        word[0] = 1'bx;
                    if (ch == 0 && $test$plusargs("data_z"))
                        word[0] = 1'bz;
                    if ($isunknown({addr, word}))
                        $fatal(1, "write ch=%0d unknown DMA=%h data=%h size=%0d",
                               ch, addr, word, BYTES);
                    foreach (data[i])
                        data[i] = word[i*8 +: 8];
                    write_mem(addr, data);
                    last_write[ch] = $time;
                end
                $display("DONE ch=%0d t=%0t words=%0d", ch, $time, bus.size[ch] / BYTES);
                bus.state[ch] = bus.DONE;
            end
        end
    end
endmodule
