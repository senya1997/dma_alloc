`include "channel_config_pkg.svh"
`include "dma_mem_access_pkg.sv"

module dummy_fpga
    import channel_config_pkg::*;
    import dma_mem_access_pkg::mem_bytes_t;
    import dma_mem_access_pkg::read_mem;
    import dma_mem_access_pkg::write_mem;
(
    input bit clk_i,
    dma_channels_if channels_if
);
    // Параметры контрольной последовательности совпадают с pattern() в test_application.c.
    localparam int unsigned CHANNEL_STRIDE = 37;
    localparam int unsigned PATTERN_PERIOD = 256;

    time last_write[CHANNEL_COUNT];

    for (genvar ch = 0; ch < CHANNEL_COUNT; ++ch) begin : g_channel
        localparam int unsigned DATA_WIDTH = CHANNEL_DATA_WIDTH[ch];
        localparam int unsigned WORD_BYTES = DATA_WIDTH / 8;

        mem_bytes_t data;
        logic [63:0] addr;
        logic [DATA_WIDTH-1:0] word;

        // C запускает и опрашивает каналы на положительном фронте.
        // Отрицательный фронт исключает гонку при переходе в DONE.
        initial begin
            string addr_fault;
            string data_fault;

            if (ch == 0) begin
                void'($value$plusargs("addr_%s", addr_fault));
                void'($value$plusargs("data_%s", data_fault));
            end
            data = new[WORD_BYTES];
            forever begin
                wait (channels_if.state[ch] == channels_if.BUSY);
                $display("START ch=%0d t=%0t DMA=0x%0h size=%0d", ch, $time, channels_if.addr[ch], channels_if.size[ch]);
                for (int unsigned offset = 0; offset < channels_if.size[ch]; offset += WORD_BYTES) begin
                    repeat (CYCLES_PER_WORD[ch]) @(negedge clk_i);
                    addr = channels_if.addr[ch] + offset;
                    if (addr_fault == "x") begin
                        addr[0] = 1'bx;
                    end
                    if (addr_fault == "z") begin
                        addr[0] = 1'bz;
                    end
                    if ($isunknown(addr)) begin
                        $fatal(1, "Чтение ch=%0d, неизвестный адрес DMA=0x%0h size=%0d", ch, addr,
                               WORD_BYTES);
                    end
                    read_mem(addr, data);
                    foreach (data[i]) begin
                        word[i*8+:8] = data[i];
                    end
                    for (int unsigned i = 0; i < WORD_BYTES; ++i) begin
                        if (word[i*8+:8] !== 8'(ch * CHANNEL_STRIDE + offset + i + (offset + i) / PATTERN_PERIOD)) begin
                            $fatal(1, "Чтение ch=%0d, несовпадение данных DMA=0x%0h, байт %0d", ch,
                                   addr, i);
                        end
                    end
                    word = ~word;
                    if (data_fault == "x") begin
                        word[0] = 1'bx;
                    end
                    if (data_fault == "z") begin
                        word[0] = 1'bz;
                    end
                    if ($isunknown({addr, word})) begin
                        $fatal(1, "Запись ch=%0d, неизвестные биты DMA=0x%0h data=0x%0h size=%0d", ch,
                               addr, word, WORD_BYTES);
                    end
                    foreach (data[i]) begin
                        data[i] = word[i*8+:8];
                    end
                    write_mem(addr, data);
                    last_write[ch] = $time;
                end
                $display("DONE ch=%0d t=%0t words=%0d", ch, $time, channels_if.size[ch] / WORD_BYTES);
                channels_if.state[ch] = channels_if.DONE;
            end
        end
    end
endmodule
