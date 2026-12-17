cmake_minimum_required(VERSION 3.3...3.21)
project(dma_alloc LANGUAGES C)

add_library(dma_alloc STATIC src/dma_alloc.c src/dma_alloc_init.c)
target_include_directories(dma_alloc PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)

if(CMAKE_VERSION VERSION_LESS 3.21)
    # Старые версии CMake не знают значения 17 для C_STANDARD.
    target_compile_options(dma_alloc PRIVATE -std=c17)
else()
    set_target_properties(dma_alloc PROPERTIES C_STANDARD 17
                                              C_STANDARD_REQUIRED ON
                                              C_EXTENSIONS OFF)
endif()

option(BUILD_TESTING "Собирать тесты ядра для хоста" OFF)
if(BUILD_TESTING)
    enable_testing()
    foreach(test_name test_dma_alloc test_dma_alloc_init test_dma_alloc_large)
        add_executable(${test_name} src/tests/${test_name}.c)
        target_link_libraries(${test_name} PRIVATE dma_alloc)
        add_test(NAME ${test_name} COMMAND ${test_name})
    endforeach()
endif()

set(DMA_MEM_CONFIG test_configs CACHE STRING "Каталог карты памяти в configs")
add_library(dma_config STATIC EXCLUDE_FROM_ALL configs/${DMA_MEM_CONFIG}/mem_configs.c)
target_include_directories(dma_config PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)

if(BUILD_TESTING AND DMA_MEM_CONFIG STREQUAL "test_configs")
    add_executable(test_mem_configs configs/test_configs/test_mem_configs.c)
    target_link_libraries(test_mem_configs PRIVATE dma_config dma_alloc)
    add_test(NAME test_mem_configs COMMAND test_mem_configs)
endif()
