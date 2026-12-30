#!/bin/sh
set -eu

tbn=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
vip=${XILINX_VIP:-"$tbn/ip/xilinx_vip"}
if [ ! -f "$vip/hdl/axi_vip_pkg.sv" ] && [ -n "${XILINX_VIVADO:-}" ]; then
    vip="$XILINX_VIVADO/data/xilinx_vip"
fi
if [ ! -f "$vip/hdl/axi_vip_pkg.sv" ]; then
    echo "Укажите в XILINX_VIP путь к data/xilinx_vip из Vivado 2019.2" >&2
    exit 1
fi
vip=$(CDPATH= cd -- "$vip" && pwd)
master="$tbn/ip/axi4_master_aw32_dw128_vip"
slave="$tbn/ip/xcg_axi4_slave_vip"

# Отдельная work исключает смешение заглушек и пакета с импортами DPI-C.
mkdir -p "$tbn/../../../build-axi-vip"
cd "$tbn/../../../build-axi-vip"
if [ ! -f work/_info ]; then
    vlib work
fi

vlog -sv "+incdir+$vip/include" "+incdir+$vip/hdl" \
    "$vip/hdl/axi_vip_axi4pc.sv" \
    "$vip/hdl/xil_common_vip_pkg.sv" \
    "$vip/hdl/axi_vip_pkg.sv" \
    "$vip/hdl/axi_vip_if.sv" \
    "$slave/hdl/axi_vip_v1_1_vl_rfs.sv" \
    "$master/sim/axi4_master_aw32_dw128_vip_pkg.sv" \
    "$master/sim/axi4_master_aw32_dw128_vip.sv" \
    "$slave/sim/xcg_axi4_slave_vip_pkg.sv" \
    "$slave/sim/xcg_axi4_slave_vip.sv" > vip_compile.log 2>&1 || {
    cat vip_compile.log >&2
    exit 1
}
echo "Компиляция IP (подробности в $PWD/vip_compile.log)"
tail -n 1 vip_compile.log

# Каталог заглушек должен предшествовать sv_adapter при поиске dpi_mem_access_pkg.sv.
vlog -sv -timescale 1ns/1ps "+incdir+$tbn" "+incdir+$tbn/stubs" "+incdir+$tbn/../sv_adapter" \
    "+incdir+$tbn/../../../include" \
    "$tbn/dma_axi_vip_channel.sv" \
    "$tbn/dma_axi_vip_tb.sv"

# Журнал vsim сохраняет UTF-8 даже при перекодировке кириллицы в консоли.
: > vip.log
result=0
vsim -c -onfinish exit work.dma_axi_vip_tb -l vip.log -do 'run -all; quit -f' > vsim.out 2>&1 || result=$?
if [ ! -s vip.log ]; then
    cat vsim.out >&2
    exit 1
fi

# Часть проверок axi_vip_if печатает ERROR через $display, минуя счётчик ошибок QuestaSim.
if [ "$result" -ne 0 ] || ! grep -q '^# DMA_AXI_VIP_PASS$' vip.log ||
    grep -Eq '^# ERROR:|\*\* (Error|Fatal)|Errors: [1-9]' vip.log ||
    [ "$(grep -c '] write_mem ' vip.log)" -ne 3 ] ||
    [ "$(grep -c '] read_mem ' vip.log)" -ne 1 ]; then
    cat vip.log >&2
    echo "Симуляция AXI VIP не прошла" >&2
    exit 1
fi

sed -n '/^# run -all/,$p' vip.log
