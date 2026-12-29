`ifndef DPI_MEM_ACCESS_PKG_SV
`define DPI_MEM_ACCESS_PKG_SV

// Вместо импортов DPI-C в этой сборке используются обычные функции SystemVerilog.
package dpi_mem_access_pkg;
    function automatic int unsigned dpi_memory_write(input longint unsigned dma_addr, input byte unsigned data[]);
        foreach (data[i]) begin
            if (data[i] != 8'(dma_addr + i)) begin
                $fatal(1, "S2MM 0x%0h, байт %0d, ожидался 0x%02h, получен 0x%02h", dma_addr, i,
                       8'(dma_addr + i), data[i]);
            end
        end
        $display("[%0t] write_mem 0x%0h, %0d байт, от 0x%02h до 0x%02h", $time, dma_addr, data.size(), data[0],
                 data[data.size()-1]);
        return 0;
    endfunction

    function automatic int unsigned dpi_memory_read(input longint unsigned dma_addr, inout byte unsigned data[]);
        foreach (data[i]) begin
            data[i] = 8'(dma_addr + i);
        end
        $display("[%0t] read_mem  0x%0h, %0d байт, от 0x%02h до 0x%02h", $time, dma_addr, data.size(), data[0],
                 data[data.size()-1]);
        return 0;
    endfunction
endpackage

`endif  // DPI_MEM_ACCESS_PKG_SV
