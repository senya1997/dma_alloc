`timescale 1ns / 1ps

`include "axi_dma_memory_pkg.svh"

module dma_axi_vip_channel
    import axi_vip_pkg::*;
    import axi_dma_memory_pkg::axi_dma_memory_slave;
    import axi4_master_aw32_dw128_vip_pkg::*;
    import xcg_axi4_slave_vip_pkg::xcg_axi4_slave_vip_slv_t;
#(
    parameter string CHANNEL_NAME,
    parameter bit ENABLE_MM2S
) (
    input wire aclk_i,
    input wire aresetn_i
);
    localparam int unsigned   ADDR_WIDTH = axi4_master_aw32_dw128_vip_VIP_ADDR_WIDTH;
    localparam int unsigned   DATA_WIDTH = axi4_master_aw32_dw128_vip_VIP_DATA_WIDTH;
    localparam int unsigned   ID_WIDTH   = axi4_master_aw32_dw128_vip_VIP_ID_WIDTH;
    localparam int unsigned   BUS_BYTES  = DATA_WIDTH / 8;

    localparam int unsigned   MAX_BEATS  = 1 << $bits(xil_axi_len_t);
    localparam xil_axi_size_t FULL_SIZE  = xil_axi_size_t'($clog2(BUS_BYTES));

    wire [ID_WIDTH-1:0] awid;
    wire [ADDR_WIDTH-1:0] awaddr;
    wire [7:0] awlen;
    wire [2:0] awsize;
    wire [1:0] awburst;
    wire awlock;
    wire [3:0] awcache;
    wire [2:0] awprot;
    wire [3:0] awregion;
    wire [3:0] awqos;
    wire awvalid;
    wire awready;
    wire [DATA_WIDTH-1:0] wdata;
    wire [BUS_BYTES-1:0] wstrb;
    wire wlast;
    wire wvalid;
    wire wready;
    wire [ID_WIDTH-1:0] bid;
    wire [1:0] bresp;
    wire bvalid;
    wire bready;
    wire [ID_WIDTH-1:0] arid;
    wire [ADDR_WIDTH-1:0] araddr;
    wire [7:0] arlen;
    wire [2:0] arsize;
    wire [1:0] arburst;
    wire arlock;
    wire [3:0] arcache;
    wire [2:0] arprot;
    wire [3:0] arregion;
    wire [3:0] arqos;
    wire arvalid;
    wire arready;
    wire [ID_WIDTH-1:0] rid;
    wire [DATA_WIDTH-1:0] rdata;
    wire [1:0] rresp;
    wire rlast;
    wire rvalid;
    wire rready;

    axi4_master_aw32_dw128_vip i_datamover (
        .aclk(aclk_i),
        .aresetn(aresetn_i),
        .m_axi_awid(awid),
        .m_axi_awaddr(awaddr),
        .m_axi_awlen(awlen),
        .m_axi_awsize(awsize),
        .m_axi_awburst(awburst),
        .m_axi_awlock(awlock),
        .m_axi_awcache(awcache),
        .m_axi_awprot(awprot),
        .m_axi_awregion(awregion),
        .m_axi_awqos(awqos),
        .m_axi_awvalid(awvalid),
        .m_axi_awready(awready),
        .m_axi_wdata(wdata),
        .m_axi_wstrb(wstrb),
        .m_axi_wlast(wlast),
        .m_axi_wvalid(wvalid),
        .m_axi_wready(wready),
        .m_axi_bid(bid),
        .m_axi_bresp(bresp),
        .m_axi_bvalid(bvalid),
        .m_axi_bready(bready),
        .m_axi_arid(arid),
        .m_axi_araddr(araddr),
        .m_axi_arlen(arlen),
        .m_axi_arsize(arsize),
        .m_axi_arburst(arburst),
        .m_axi_arlock(arlock),
        .m_axi_arcache(arcache),
        .m_axi_arprot(arprot),
        .m_axi_arregion(arregion),
        .m_axi_arqos(arqos),
        .m_axi_arvalid(arvalid),
        .m_axi_arready(arready),
        .m_axi_rid(rid),
        .m_axi_rdata(rdata),
        .m_axi_rresp(rresp),
        .m_axi_rlast(rlast),
        .m_axi_rvalid(rvalid),
        .m_axi_rready(rready)
    );

    xcg_axi4_slave_vip #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .WID_WIDTH (ID_WIDTH),
        .RID_WIDTH (ID_WIDTH)
    ) i_ddr (
        .aclk(aclk_i),
        .aresetn(aresetn_i),
        .s_axi_awid(awid),
        .s_axi_awaddr(awaddr),
        .s_axi_awlen(awlen),
        .s_axi_awsize(awsize),
        .s_axi_awburst(awburst),
        .s_axi_awlock(awlock),
        .s_axi_awcache(awcache),
        .s_axi_awprot(awprot),
        .s_axi_awregion(awregion),
        .s_axi_awqos(awqos),
        .s_axi_awvalid(awvalid),
        .s_axi_awready(awready),
        .s_axi_wdata(wdata),
        .s_axi_wstrb(wstrb),
        .s_axi_wlast(wlast),
        .s_axi_wvalid(wvalid),
        .s_axi_wready(wready),
        .s_axi_bid(bid),
        .s_axi_bresp(bresp),
        .s_axi_bvalid(bvalid),
        .s_axi_bready(bready),
        .s_axi_arid(arid),
        .s_axi_araddr(araddr),
        .s_axi_arlen(arlen),
        .s_axi_arsize(arsize),
        .s_axi_arburst(arburst),
        .s_axi_arlock(arlock),
        .s_axi_arcache(arcache),
        .s_axi_arprot(arprot),
        .s_axi_arregion(arregion),
        .s_axi_arqos(arqos),
        .s_axi_arvalid(arvalid),
        .s_axi_arready(arready),
        .s_axi_rid(rid),
        .s_axi_rdata(rdata),
        .s_axi_rresp(rresp),
        .s_axi_rlast(rlast),
        .s_axi_rvalid(rvalid),
        .s_axi_rready(rready)
    );

    axi4_master_aw32_dw128_vip_mst_t master;
    xcg_axi4_slave_vip_slv_t slave;
    axi_dma_memory_slave #(
        .AGENT_T(xcg_axi4_slave_vip_slv_t),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) memory;

    task automatic start();
        master = new({CHANNEL_NAME, "_master"}, i_datamover.inst.IF);
        slave  = new({CHANNEL_NAME, "_slave"}, i_ddr.inst.IF);
        memory = new(CHANNEL_NAME, slave, 1'b1, ENABLE_MM2S);
        memory.start();
        master.set_nobackpressure_readies();
        master.start_master();
    endtask

    // При SUPPORTS_NARROW=0 обёртка Slave подменяет AxSIZE внутри VIP полной шириной.
    // Проверяем исходные сигналы до преобразования полей адреса в двухсостоянийные типы.
    always @(posedge aclk_i) begin
        if (aresetn_i && awvalid && awready) begin
            assert (!$isunknown({awaddr, awlen, awburst, awlock}) && awsize === FULL_SIZE)
            else begin
                $fatal(1, "[%s] Некорректный адрес или размер записи AXI4", CHANNEL_NAME);
            end
        end
        if (aresetn_i && arvalid && arready) begin
            assert (ENABLE_MM2S && !$isunknown({araddr, arlen, arburst, arlock}) && arsize === FULL_SIZE)
            else begin
                $fatal(1, "[%s] Недопустимое чтение AXI4", CHANNEL_NAME);
            end
        end
    end

    task automatic s2mm(input logic [ADDR_WIDTH-1:0] addr, input int unsigned beats, input byte unsigned first_byte);
        bit [MAX_BEATS*DATA_WIDTH-1:0] data;
        xil_axi_resp_t response;

        $display("[%0t] %s S2MM 0x%0h, AxLEN=%0d", $time, CHANNEL_NAME, addr, beats - 1);
        for (int unsigned i = 0; i < beats * BUS_BYTES; i++) begin
            data[i*8+:8] = 8'(first_byte + i);
        end
        master.AXI4_WRITE_BURST(.id(0), .addr(addr), .len(beats - 1), .size(FULL_SIZE), .burst(XIL_AXI_BURST_TYPE_INCR),
                                .lock(XIL_AXI_ALOCK_NOLOCK), .cache(XIL_AXI_CACHE_NORM_NONCACHEABLE_BUFFERABLE), .prot(0),
                                .region(0), .qos(0), .awuser('0), .data(data), .wuser('0), .resp(response));
        if (response != XIL_AXI_RESP_OKAY) begin
            $fatal(1, "[%s] S2MM 0x%0h, неверный BRESP 0x%0h", CHANNEL_NAME, addr, response);
        end
    endtask

    task automatic mm2s(input logic [ADDR_WIDTH-1:0] addr, input int unsigned beats, input byte unsigned first_byte);
        bit [MAX_BEATS*DATA_WIDTH-1:0] data;
        xil_axi_resp_t [MAX_BEATS-1:0] response;
        xil_axi_data_beat [MAX_BEATS-1:0] ruser;

        $display("[%0t] %s MM2S 0x%0h, AxLEN=%0d", $time, CHANNEL_NAME, addr, beats - 1);
        master.AXI4_READ_BURST(.id(1), .addr(addr), .len(beats - 1), .size(FULL_SIZE), .burst(XIL_AXI_BURST_TYPE_INCR),
                               .lock(XIL_AXI_ALOCK_NOLOCK), .cache(XIL_AXI_CACHE_NORM_NONCACHEABLE_BUFFERABLE), .prot(0),
                               .region(0), .qos(0), .aruser('0), .data(data), .resp(response), .ruser(ruser));
        for (int unsigned beat = 0; beat < beats; beat++) begin
            if (response[beat] != XIL_AXI_RESP_OKAY) begin
                $fatal(1, "[%s] MM2S 0x%0h, неверный RRESP 0x%0h", CHANNEL_NAME, addr, response[beat]);
            end
        end
        for (int unsigned i = 0; i < beats * BUS_BYTES; i++) begin
            if (data[i*8+:8] !== 8'(first_byte + i)) begin
                $fatal(1, "[%s] MM2S 0x%0h, ошибка в байте %0d, получен 0x%02h", CHANNEL_NAME, addr, i,
                       data[i*8+:8]);
            end
        end
    endtask
endmodule
