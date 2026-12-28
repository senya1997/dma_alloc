`timescale 1ns/1ps

package dma_mem_access_pkg;
    import dpi_mem_access_pkg::*;
    typedef byte unsigned mem_bytes_t[];

    function automatic void write_mem(input longint unsigned dma_addr,
                                      const ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0)
            $fatal(1, "write DMA=%h zero size", dma_addr);
        status = dpi_memory_write(dma_addr, data);
        if (status != 0)
            $fatal(1, "write DMA=%h size=%0d status=%0d", dma_addr, data.size(), status);
    endfunction

    function automatic void read_mem(input longint unsigned dma_addr,
                                     ref mem_bytes_t data);
        int unsigned status;
        if (data.size() == 0)
            $fatal(1, "read DMA=%h zero size", dma_addr);
        status = dpi_memory_read(dma_addr, data);
        if (status != 0)
            $fatal(1, "read DMA=%h size=%0d status=%0d", dma_addr, data.size(), status);
    endfunction
endpackage
