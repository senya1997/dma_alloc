`timescale 1ns/1ps

package dma_mem_access_pkg;
    import dpi_mem_access_pkg::*;
    typedef byte unsigned mem_bytes_t[];

    // Коды dma_alloc_status_e из dma_alloc.h, возвращаемые при доступе через DPI-C.
    function automatic string access_error(input int unsigned status);
        case (status)
            1: return "invalid byte array";
            2: return "memory not initialized";
            4: return "exceeds buffer";
            6: return "no active buffer";
            default: return "unknown memory error";
        endcase
    endfunction

    function automatic void write_mem(input longint unsigned dma_addr,
                                      const ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0)
            $fatal(1, "write DMA=%h zero size", dma_addr);
        status = dpi_memory_write(dma_addr, data);
        if (status != 0)
            $fatal(1, "write DMA=%h size=%0d status=%0d %s",
                   dma_addr, data.size(), status, access_error(status));
    endfunction

    function automatic void read_mem(input longint unsigned dma_addr,
                                     ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0)
            $fatal(1, "read DMA=%h zero size", dma_addr);
        status = dpi_memory_read(dma_addr, data);
        if (status != 0)
            $fatal(1, "read DMA=%h size=%0d status=%0d %s",
                   dma_addr, data.size(), status, access_error(status));
    endfunction
endpackage
