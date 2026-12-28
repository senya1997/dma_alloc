`timescale 1ns/1ps

package dpi_mem_access_pkg;
    import "DPI-C" function int unsigned dpi_memory_read(
        input longint unsigned dma_addr, inout byte unsigned data[]);
    import "DPI-C" function int unsigned dpi_memory_write(
        input longint unsigned dma_addr, input byte unsigned data[]);
endpackage
