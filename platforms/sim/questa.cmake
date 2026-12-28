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

set(sv_sources
    ${CMAKE_CURRENT_SOURCE_DIR}/sv_adapter/dpi_mem_access_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/sv_adapter/dma_mem_access_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/sim_control.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/dummy_fpga.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/tb_top.sv
)

add_custom_command(
    OUTPUT dma_dpi.h
    COMMAND ${CMAKE_COMMAND}
        "-Dvlib=${VLIB}"
        -P ${CMAKE_CURRENT_SOURCE_DIR}/init_work.cmake
    COMMAND ${VLOG}
        -sv
        -dpiheader dma_dpi.h
        ${sv_sources}
    # vlog не обновляет метку времени при неизменном наборе прототипов.
    COMMAND ${CMAKE_COMMAND} -E touch_nocreate dma_dpi.h
    DEPENDS
        ${sv_sources}
        ${CMAKE_CURRENT_SOURCE_DIR}/init_work.cmake
    VERBATIM
)

add_library(dma_sim SHARED
    dma_dpi.h
    dpi_application.c
    dpi_control.c
    dpi_memory.c
    test/test_application.c
)

target_include_directories(dma_sim
    PRIVATE
        ${CMAKE_CURRENT_BINARY_DIR}
)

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
    add_questa_test(after_free "read DMA=.* size=4 status=6" "no active buffer")
    add_questa_test(cross_boundary "read DMA=.* size=4 status=4" "exceeds buffer")
    add_questa_test(invalid_size "submit ch=0 invalid size=3" "width=32")
    add_questa_test(busy "submit ch=0 busy" "size=1024")
    add_questa_test(timeout "application_main failed" "wait ch=0 timeout cycles=1")

    foreach(bit_value x z)
        string(TOUPPER "${bit_value}" upper_bit)

        add_questa_test(addr_${bit_value}
            "read ch=0 unknown DMA="
            "DMA=[0-9a-fA-F]*[${bit_value}${upper_bit}]"
        )

        add_questa_test(data_${bit_value}
            "write ch=0 unknown DMA="
            "data=[0-9a-fA-F]*[${bit_value}${upper_bit}]"
        )
    endforeach()
endif()
