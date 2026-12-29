# Два канала DMA с AXI4 VIP

Из корня репозитория запустите команду ниже. Нужны `vlib`, `vlog` и `vsim` из QuestaSim в `PATH` и настроенная лицензия. Сборка C, загрузка `dma_sim.so` и запуск Vivado не требуются.

```sh
platforms/sim/tbn/run_questa.sh
```

Скрипт использует отдельную библиотеку `build-axi-vip/work`. Успешный запуск завершается с кодом 0 и печатает `DMA_AXI_VIP_PASS`. Скрипт проверяет число вызовов заглушек и сообщения об ошибках, включая `ERROR:` от Xilinx. Полные журналы находятся в `build-axi-vip/vip_compile.log` и `build-axi-vip/vip.log`.

## Сценарий

[Стенд](dma_axi_vip_tb.sv) запускает два экземпляра [канала](dma_axi_vip_channel.sv) с общим ACLK 100 МГц и начальным сбросом. У каждого канала свои Master VIP вместо DataMover, параметризованный `xcg_axi4_slave_vip`, агенты и объект [axi_dma_memory_slave](axi_dma_memory_pkg.svh). Сгенерированный Master и тип `xcg_axi4_slave_vip_slv_t` рассчитаны на 32 бита адреса, 128 бит данных и 1 бит ID. Для другой ширины нужны согласованные типы агентов и источник трафика соответствующей ширины.

| Канал | Направление | Адрес | Слов по 16 байт | Байты |
|---|---|---|---:|---|
| CH0 | S2MM | `0x1000` | 4 | `00…3f` |
| CH0 | S2MM | `0x2040` | 1 | `40…4f` |
| CH1 | S2MM | `0x3080` | 2 | `80…9f` |
| CH1 | MM2S | `0x40c0` | 3 | `c0…ef` |

CH0 последовательно записывает в два буфера. В это же время CH1 запускает запись и чтение параллельно. Для каждого буфера задан один выровненный INCR burst. Master ждёт завершения обменов и проверяет BRESP, каждый RRESP и байты чтения. Общий предел теста — 1000 тактов.

Класс передаёт один массив байтов на burst в [dma_mem_access_pkg](../sv_adapter/dma_mem_access_pkg.sv). Вместо пакета с импортами DPI-C скрипт компилирует [заглушки](stubs/dpi_mem_access_pkg.sv) с тем же именем пакета. Они печатают адрес, длину и крайние байты, проверяют данные записи и формируют данные чтения. Значение каждого байта равно младшим восьми битам его адреса. Буферы заданы адресами и длинами, записанные данные не сохраняются. Проверка отображений C, сброс в середине обмена, статистика завершений и watchdog по отдельным фазам AXI в этот тест не входят.

## Локальные зависимости

В текущем рабочем каталоге нужные исходники уже лежат в `platforms/sim/tbn/ip/`. Git их игнорирует. Для нового рабочего каталога распакуйте файлы из предоставленных архивов с сохранением путей.

```sh
ip=platforms/sim/tbn/ip
mkdir -p "$ip"
tar -xzf /path/to/AXI_VIP.tar.gz -C "$ip" \
    axi4_master_aw32_dw128_vip/sim/axi4_master_aw32_dw128_vip.sv \
    axi4_master_aw32_dw128_vip/sim/axi4_master_aw32_dw128_vip_pkg.sv \
    xcg_axi4_slave_vip/hdl/axi_vip_v1_1_vl_rfs.sv \
    xcg_axi4_slave_vip/sim/xcg_axi4_slave_vip.sv \
    xcg_axi4_slave_vip/sim/xcg_axi4_slave_vip_pkg.sv
tar -xf /path/to/xilinx_vip.tar -C "$ip" xilinx_vip/hdl xilinx_vip/include
```

Второй архив можно заменить каталогом `data/xilinx_vip` из Vivado 2019.2, указав его в `XILINX_VIP`. Использованы обёртки AXI VIP 1.1 rev. 6 из Vivado 2019.2.1. В файле `xilinx_vip/hdl/axi_vip_pkg.sv` методы `get_wr_reactive` и `get_rd_reactive` описывают приём запросов, `get_data_beat` и `set_data_beat` задают порядок байтов. В QuestaSim 2021.2_1 предупреждения 13361 относятся к условиям `disable iff` с постоянным параметром `PROTOCOL` в `axi_vip_axi4pc.sv`. Проверки протокола включены.
