if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Для QuestaSim-64 требуется 64-битная сборка")
endif()

find_program(VLOG vlog)
find_program(VLIB vlib)
find_program(VSIM vsim)

get_filename_component(QUESTA_BIN "${VLOG}" DIRECTORY)

find_path(QUESTA_INCLUDE svdpi.h
    HINTS
        "${QUESTA_BIN}/../include"
)

if(NOT VLOG OR NOT VLIB OR NOT VSIM OR NOT QUESTA_INCLUDE)
    message(FATAL_ERROR "Добавьте bin QuestaSim в PATH и проверьте QUESTA_INCLUDE")
endif()

set(sv_includes
    ${PROJECT_SOURCE_DIR}/include/dma_alloc_status.inc
    ${CMAKE_CURRENT_SOURCE_DIR}/sv_adapter/dpi_mem_access_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/sv_adapter/dma_mem_access_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/channel_config_pkg.svh
)

set(sv_sources
    ${CMAKE_CURRENT_SOURCE_DIR}/test/dma_channels_if.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/sim_control.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/dummy_fpga.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/tb_top.sv
)

add_custom_command(
    OUTPUT sv_compile.stamp
    COMMAND ${CMAKE_COMMAND}
        "-Dvlib=${VLIB}"
        -P ${CMAKE_CURRENT_SOURCE_DIR}/init_work.cmake
    COMMAND ${VLOG}
        -sv -mfcu -timescale 1ns/1ps
        "+incdir+${PROJECT_SOURCE_DIR}/include"
        "+incdir+${CMAKE_CURRENT_SOURCE_DIR}/sv_adapter"
        "+incdir+${CMAKE_CURRENT_SOURCE_DIR}/test"
        ${sv_sources}
    COMMAND ${CMAKE_COMMAND} -E touch sv_compile.stamp
    DEPENDS
        ${sv_includes}
        ${sv_sources}
        ${CMAKE_CURRENT_SOURCE_DIR}/init_work.cmake
    VERBATIM
)

add_custom_target(dma_sim_sv
    DEPENDS
        sv_compile.stamp
)

add_library(dma_sim SHARED
    dma_dpi_memory.c
    test/dpi_application.c
    test/dpi_control.c
    test/test_application.c
)

add_dependencies(dma_sim dma_sim_sv)

target_include_directories(dma_sim SYSTEM
    PRIVATE
        ${QUESTA_INCLUDE}
)

target_link_libraries(dma_sim
    PRIVATE
        dma_platform
        dma_config
)

set_target_properties(dma_sim
    PROPERTIES
        PREFIX ""
)

if(BUILD_TESTING)
    function(add_questa_test scenario fatal reason)
        add_test(
            NAME questa_${scenario}
            COMMAND ${CMAKE_COMMAND}
                "-Dvsim=${VSIM}"
                "-Dscenario=${scenario}"
                "-Dfatal=${fatal}"
                "-Dreason=${reason}"
                -P ${CMAKE_CURRENT_SOURCE_DIR}/test/run_questa.cmake
        )

        # Общая библиотека work и transcript не допускают параллельных запусков.
        set_tests_properties(questa_${scenario}
            PROPERTIES
                TIMEOUT 60
                RUN_SERIAL TRUE
        )
    endfunction()

    add_questa_test(dma "" "")
    add_questa_test(after_free "Чтение DMA=0x.* size=4 status=6" "нет активного буфера")
    add_questa_test(cross_boundary "Чтение DMA=0x.* size=4 status=4" "выход за границу буфера")
    add_questa_test(invalid_size "Запуск DMA ch=0, неверный размер size=3" "width=32")
    add_questa_test(busy "Запуск DMA ch=0, канал занят" "size=1024")
    add_questa_test(timeout "Ошибка application_main" "wait ch=0 timeout cycles=1")

    foreach(bit_value x z)
        string(TOUPPER "${bit_value}" upper_bit)

        add_questa_test(addr_${bit_value}
            "Чтение ch=0, неизвестный адрес DMA="
            "DMA=0x[0-9a-fA-F]*[${bit_value}${upper_bit}]"
        )

        add_questa_test(data_${bit_value}
            "Запись ch=0, неизвестные биты DMA="
            "data=0x[0-9a-fA-F]*[${bit_value}${upper_bit}]"
        )
    endforeach()
endif()
