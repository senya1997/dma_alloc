add_library(dma_memory STATIC
    dma_memory.c
)

target_include_directories(dma_memory
    PUBLIC
        ${CMAKE_CURRENT_SOURCE_DIR}
        ${PROJECT_SOURCE_DIR}/include
)

if(BUILD_TESTING)
    add_executable(test_dma_memory
        test/test_dma_memory.c
    )

    target_link_libraries(test_dma_memory
        PRIVATE
            dma_memory
    )

    add_test(
        NAME test_dma_memory
        COMMAND test_dma_memory
    )
endif()

add_library(dma_platform STATIC
    dma_alloc_platform.c
)

target_link_libraries(dma_platform
    PUBLIC
        dma_memory
        dma_alloc
)

if(BUILD_TESTING)
    add_executable(test_dma_platform
        test/test_dma_platform.c
    )

    target_link_libraries(test_dma_platform
        PRIVATE
            dma_platform
            -Wl,--wrap=mmap,--wrap=munmap
    )

    add_test(
        NAME test_dma_platform
        COMMAND test_dma_platform
    )
endif()

if(BUILD_QUESTA)
    include(questa.cmake)
endif()
