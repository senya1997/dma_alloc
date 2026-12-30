`ifndef DMA_MEM_ACCESS_PKG_SV
`define DMA_MEM_ACCESS_PKG_SV

`include "dpi_mem_access_pkg.sv"

package dma_mem_access_pkg;
    import dpi_mem_access_pkg::*;

    typedef byte unsigned mem_bytes_t[];

    // Коды dma_alloc_status_e из dma_alloc.h, возвращаемые при доступе через DPI-C.
    localparam int unsigned DMA_ALLOC_OK = 0;
    localparam int unsigned DMA_ALLOC_ERR_ARGUMENT = 1;
    localparam int unsigned DMA_ALLOC_ERR_STATE = 2;
    localparam int unsigned DMA_ALLOC_ERR_NO_RANGE = 4;
    localparam int unsigned DMA_ALLOC_ERR_UNKNOWN_ADDRESS = 6;

    function automatic string access_error(input int unsigned status);
        case (status)
            DMA_ALLOC_ERR_ARGUMENT: return "некорректный массив байтов";
            DMA_ALLOC_ERR_STATE: return "память не инициализирована";
            DMA_ALLOC_ERR_NO_RANGE: return "выход за границу буфера";
            DMA_ALLOC_ERR_UNKNOWN_ADDRESS: return "нет активного буфера";
            default: return "неизвестная ошибка памяти";
        endcase
    endfunction

    function automatic void write_mem(input longint unsigned dma_addr, const ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0) begin
            $fatal(1, "Запись DMA=0x%0h, нулевой размер", dma_addr);
        end
        status = dpi_memory_write(dma_addr, data);
        if (status != DMA_ALLOC_OK) begin
            $fatal(1, "Запись DMA=0x%0h size=%0d status=%0d, %s", dma_addr, data.size(), status, access_error(status));
        end
    endfunction

    function automatic void read_mem(input longint unsigned dma_addr, ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0) begin
            $fatal(1, "Чтение DMA=0x%0h, нулевой размер", dma_addr);
        end
        status = dpi_memory_read(dma_addr, data);
        if (status != DMA_ALLOC_OK) begin
            $fatal(1, "Чтение DMA=0x%0h size=%0d status=%0d, %s", dma_addr, data.size(), status, access_error(status));
        end
    endfunction
endpackage

`endif  // DMA_MEM_ACCESS_PKG_SV
