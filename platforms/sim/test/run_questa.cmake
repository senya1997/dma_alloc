# Каждый сценарий получает новый процесс с неинициализированным ядром.
set(ENV{DMA_SIM_CASE} "")
set(plusarg)

if(scenario MATCHES "^(addr|data)_[xz]$")
    set(plusarg "+${scenario}")
elseif(NOT scenario STREQUAL "dma")
    set(ENV{DMA_SIM_CASE} "${scenario}")
endif()

# В QuestaSim 2021.2_1 кириллица сохраняется в UTF-8 в журнале, но искажается в stdout.
file(WRITE transcript "")
execute_process(
    COMMAND "${vsim}"
        -c
        -l transcript
        -onfinish exit
        -sv_lib ./dma_sim
        work.tb_top
        ${plusarg}
        -do "run -all; quit -f"
    RESULT_VARIABLE result
    OUTPUT_VARIABLE console
    ERROR_VARIABLE stderr
    TIMEOUT 50
)

file(READ transcript log)
if(NOT log)
    set(log "${console}")
endif()
set(log "${log}\n${stderr}")
message("${log}")

if(NOT result MATCHES "^[0-9]+$")
    message(FATAL_ERROR "vsim: ${result}")
endif()

if(scenario STREQUAL "dma")
    if(
        NOT result EQUAL 0 OR
        NOT log MATCHES "DMA_SIM_PASS" OR
        NOT log MATCHES "CONCURRENT_WRITE" OR
        log MATCHES "[*][*] (Fatal|Error)|Errors: [1-9]"
    )
        message(FATAL_ERROR "Не пройден тест трёх каналов")
    endif()
elseif(
    NOT log MATCHES "[*][*] Fatal: ${fatal}" OR
    NOT log MATCHES "${reason}" OR
    NOT log MATCHES "Errors: 1," OR
    log MATCHES "DMA_SIM_PASS"
)
    message(FATAL_ERROR "Нет ожидаемой диагностики для ${scenario}")
endif()
