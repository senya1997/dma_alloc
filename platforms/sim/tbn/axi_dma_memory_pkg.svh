`ifndef AXI_DMA_MEMORY_PKG_SVH
`define AXI_DMA_MEMORY_PKG_SVH

`include "dma_mem_access_pkg.sv"

package axi_dma_memory_pkg;
    import axi_vip_pkg::*;
    import dma_mem_access_pkg::*;

    localparam int unsigned AXI4_MAX_BEATS = 1 << $bits(xil_axi_len_t);
    // По спецификации AXI4 один burst не может пересекать границу 4 КиБ.
    localparam int unsigned AXI4_BOUNDARY_BYTES = 4 * 1024;

    class axi_dma_memory_slave #(
        type AGENT_T,
        int unsigned ADDR_WIDTH,
        int unsigned DATA_WIDTH,
        int unsigned MAX_BURST_BEATS = AXI4_MAX_BEATS
    );
        localparam int unsigned BUS_BYTES = DATA_WIDTH / 8;
        localparam int unsigned FULL_SIZE = $clog2(BUS_BYTES);

        local AGENT_T agent;
        local string channel_name;
        local bit enable_s2mm;
        local bit enable_mm2s;

        function new(string channel_name, AGENT_T agent, bit enable_s2mm, bit enable_mm2s);
            if (ADDR_WIDTH < 32 || ADDR_WIDTH > 64 || DATA_WIDTH < 32 || DATA_WIDTH > 512 || !$onehot(DATA_WIDTH)) begin
                $fatal(1, "[%s] Недопустимые ширины AXI4 ADDR=%0d DATA=%0d", channel_name, ADDR_WIDTH,
                       DATA_WIDTH);
            end
            if (MAX_BURST_BEATS == 0 || MAX_BURST_BEATS > AXI4_MAX_BEATS) begin
                $fatal(1, "[%s] MAX_BURST_BEATS=%0d вне диапазона 1..%0d", channel_name, MAX_BURST_BEATS,
                       AXI4_MAX_BEATS);
            end
            if (agent == null || !(enable_s2mm || enable_mm2s)) begin
                $fatal(1, "[%s] Нужны агент и хотя бы одно направление DMA", channel_name);
            end
            this.channel_name = channel_name;
            this.agent = agent;
            this.enable_s2mm = enable_s2mm;
            this.enable_mm2s = enable_mm2s;
        endfunction

        task start();
            agent.set_nobackpressure_readies();
            agent.start_slave();
            fork
                if (enable_s2mm) begin
                    serve_writes();
                end
                if (enable_mm2s) begin
                    serve_reads();
                end
            join_none
        endtask

        local function int unsigned checked_burst_beats(axi_transaction request, string operation);
            longint unsigned addr;
            int unsigned beats;
            int unsigned byte_count;
            bit [$bits(longint):0] last_addr;

            addr = request.get_addr();
            beats = int'(request.get_len()) + 1;
            byte_count = beats * BUS_BYTES;
            if (request.get_addr_width() != ADDR_WIDTH || request.get_data_width() != DATA_WIDTH) begin
                $fatal(1, "[%0t][%s][%s] Ширины ADDR/DATA у VIP %0d/%0d, у модели %0d/%0d", $time, channel_name,
                       operation, request.get_addr_width(), request.get_data_width(), ADDR_WIDTH, DATA_WIDTH);
            end
            if (request.get_burst() != XIL_AXI_BURST_TYPE_INCR) begin
                $fatal(1, "[%0t][%s][%s] AxBURST=%0d, требуется INCR, адрес 0x%0h", $time, channel_name,
                       operation, request.get_burst(), addr);
            end
            if (request.get_lock() != XIL_AXI_ALOCK_NOLOCK) begin
                $fatal(1, "[%0t][%s][%s] AxLOCK=%0d, требуется 0, адрес 0x%0h", $time, channel_name, operation,
                       request.get_lock(), addr);
            end
            if (request.get_size() != FULL_SIZE) begin
                $fatal(1, "[%0t][%s][%s] AxSIZE=%0d, требуется %0d, адрес 0x%0h", $time, channel_name, operation,
                       request.get_size(), FULL_SIZE, addr);
            end
            if (addr % BUS_BYTES != 0) begin
                $fatal(1, "[%0t][%s][%s] Адрес 0x%0h не выровнен на %0d байт", $time, channel_name,
                       operation, addr, BUS_BYTES);
            end
            if (beats > MAX_BURST_BEATS) begin
                $fatal(1, "[%0t][%s][%s] Адрес 0x%0h, передач %0d, максимум %0d", $time, channel_name,
                       operation, addr, beats, MAX_BURST_BEATS);
            end

            // Для ADDR_WIDTH=64 нужен 65-й бит переноса. Последний байт диапазона включён в проверку.
            last_addr = {1'b0, addr} + (byte_count - 1);
            if ((last_addr >> ADDR_WIDTH) != 0) begin
                $fatal(1, "[%0t][%s][%s] Переполнение адреса, ADDR_WIDTH=%0d, адрес 0x%0h, байт %0d",
                       $time, channel_name, operation, ADDR_WIDTH, addr, byte_count);
            end
            if ((addr % AXI4_BOUNDARY_BYTES) + byte_count > AXI4_BOUNDARY_BYTES) begin
                $fatal(1,
                       "[%0t][%s][%s] Пересечение границы AXI4 в 4 КиБ, адрес 0x%0h, байт %0d",
                       $time, channel_name, operation, addr, byte_count);
            end
            return beats;
        endfunction

        local task serve_writes();
            axi_transaction request;
            mem_bytes_t data;
            int unsigned beats;
            logic [DATA_WIDTH-1:0] word;
            logic [BUS_BYTES-1:0] strobe;

            forever begin
                agent.wr_driver.get_wr_reactive(request);
                beats = checked_burst_beats(request, "WR");
                data  = new[beats * BUS_BYTES];
                for (int unsigned beat = 0; beat < beats; beat++) begin
                    word   = request.get_data_beat(beat);
                    strobe = request.get_strb_beat(beat);
                    if (strobe !== '1) begin
                        $fatal(1, "[%0t][%s][WR] WSTRB=0x%0h, требуется 0x%0h, адрес 0x%0h, передача %0d",
                               $time, channel_name, strobe, {BUS_BYTES{1'b1}}, request.get_addr(), beat);
                    end
                    if ($isunknown(word)) begin
                        $fatal(1, "[%0t][%s][WR] X/Z в WDATA, адрес 0x%0h, передача %0d", $time, channel_name,
                               request.get_addr(), beat);
                    end
                    for (int unsigned lane = 0; lane < BUS_BYTES; lane++) begin
                        data[beat*BUS_BYTES+lane] = word[lane*8+:8];
                    end
                end
                write_mem(request.get_addr(), data);
                request.set_bresp(XIL_AXI_RESP_OKAY);
                request.set_response_delay(0);
                agent.wr_driver.send(request);
            end
        endtask

        local task serve_reads();
            axi_transaction request;
            mem_bytes_t data;
            int unsigned beats;
            logic [DATA_WIDTH-1:0] word;

            forever begin
                agent.rd_driver.get_rd_reactive(request);
                beats = checked_burst_beats(request, "RD");
                data  = new[beats * BUS_BYTES];
                read_mem(request.get_addr(), data);
                request.set_data_insertion_delay(0);
                for (int unsigned beat = 0; beat < beats; beat++) begin
                    for (int unsigned lane = 0; lane < BUS_BYTES; lane++) begin
                        word[lane*8+:8] = data[beat*BUS_BYTES+lane];
                    end
                    request.set_data_beat(beat, word);
                    request.set_rresp(beat, XIL_AXI_RESP_OKAY);
                end
                agent.rd_driver.send(request);
            end
        endtask
    endclass
endpackage

`endif  // AXI_DMA_MEMORY_PKG_SVH
