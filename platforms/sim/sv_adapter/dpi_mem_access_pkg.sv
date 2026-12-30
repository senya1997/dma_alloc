`ifndef DPI_MEM_ACCESS_PKG_SV
`define DPI_MEM_ACCESS_PKG_SV

package dpi_mem_access_pkg;
    import "DPI-C" function int unsigned dpi_memory_read(
        input longint unsigned dma_addr,
        inout byte unsigned data[]
    );
    import "DPI-C" function int unsigned dpi_memory_write(
        input longint unsigned dma_addr,
        input byte unsigned data[]
    );
endpackage

`endif  // DPI_MEM_ACCESS_PKG_SV
