if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
    message(FATAL_ERROR "Для QuestaSim-64 требуется 64-битная сборка")
endif()
find_program(VLOG vlog)
find_program(VLIB vlib)
find_program(VSIM vsim)
get_filename_component(QUESTA_BIN "${VLOG}" DIRECTORY)
find_path(QUESTA_INCLUDE svdpi.h HINTS "${QUESTA_BIN}/../include")
if(NOT VLOG OR NOT VLIB OR NOT VSIM OR NOT QUESTA_INCLUDE)
    message(FATAL_ERROR "Добавьте bin QuestaSim в PATH и проверьте QUESTA_INCLUDE")
endif()

set(sv_sources
    ${CMAKE_CURRENT_SOURCE_DIR}/dpi_memory_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/memory_pkg.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/sim_control.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/dummy_fpga.sv
    ${CMAKE_CURRENT_SOURCE_DIR}/test/tb_top.sv)
add_custom_command(OUTPUT dma_dpi.h
    COMMAND ${VLIB} work
    COMMAND ${VLOG} -sv -dpiheader dma_dpi.h ${sv_sources}
    DEPENDS ${sv_sources}
    VERBATIM)

add_library(dma_sim SHARED dma_dpi.h dpi_application.c dpi_control.c dpi_memory.c test/test_application.c)
target_include_directories(dma_sim PRIVATE ${CMAKE_CURRENT_BINARY_DIR})
target_include_directories(dma_sim SYSTEM PRIVATE ${QUESTA_INCLUDE})
target_link_libraries(dma_sim PRIVATE dma_platform dma_config)
set_target_properties(dma_sim PROPERTIES PREFIX "")

if(BUILD_TESTING)
    add_test(NAME questa_dma COMMAND ${VSIM} -c -onfinish exit
             -sv_lib ./dma_sim work.tb_top -do "run -all")
    set_tests_properties(questa_dma PROPERTIES TIMEOUT 60
        PASS_REGULAR_EXPRESSION "DMA_SIM_PASS"
        FAIL_REGULAR_EXPRESSION "\\*\\* (Fatal|Error)|Errors: [1-9]")
endif()
