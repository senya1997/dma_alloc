add_library(dma_memory STATIC dma_memory.c)
target_include_directories(dma_memory PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}
                                             ${PROJECT_SOURCE_DIR}/include)
if(BUILD_TESTING)
    add_executable(test_dma_memory test/test_dma_memory.c)
    target_link_libraries(test_dma_memory PRIVATE dma_memory)
    add_test(NAME test_dma_memory COMMAND test_dma_memory)
endif()
