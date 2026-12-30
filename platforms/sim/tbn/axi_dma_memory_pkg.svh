`ifndef AXI_DMA_MEMORY_PKG_SVH
`define AXI_DMA_MEMORY_PKG_SVH

`include "dma_mem_access_pkg.sv"

package axi_dma_memory_pkg;
    import axi_vip_pkg::*;
    import dma_mem_access_pkg::*;

    class axi_dma_memory_slave #(
        type AGENT_T,
        int unsigned ADDR_WIDTH,
        int unsigned DATA_WIDTH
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

        local function int unsigned burst_beats(axi_transaction request);
            if (request.get_addr_width() != ADDR_WIDTH || request.get_data_width() != DATA_WIDTH) begin
                $fatal(1, "[%s] Ширины адреса или данных VIP и модели не совпадают",
                       channel_name);
            end
            if (request.get_burst() != XIL_AXI_BURST_TYPE_INCR || request.get_size() != FULL_SIZE ||
                request.get_lock() != XIL_AXI_ALOCK_NOLOCK || request.get_addr() % BUS_BYTES != 0) begin
                $fatal(1, "[%s] Ожидается выровненный INCR на всю шину, адрес 0x%0h",
                       channel_name, request.get_addr());
            end
            return int'(request.get_len()) + 1;
        endfunction

        local task serve_writes();
            axi_transaction request;
            mem_bytes_t data;
            int unsigned beats;
            logic [DATA_WIDTH-1:0] word;
            logic [BUS_BYTES-1:0] strobe;

            forever begin
                agent.wr_driver.get_wr_reactive(request);
                beats = burst_beats(request);
                data  = new[beats * BUS_BYTES];
                for (int unsigned beat = 0; beat < beats; beat++) begin
                    word   = request.get_data_beat(beat);
                    strobe = request.get_strb_beat(beat);
                    if (strobe !== '1 || $isunknown(word)) begin
                        $fatal(1, "[%s] Некорректные WSTRB или WDATA, адрес 0x%0h, такт %0d",
                               channel_name, request.get_addr(), beat);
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
                beats = burst_beats(request);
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
