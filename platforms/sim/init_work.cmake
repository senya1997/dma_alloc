if(NOT EXISTS "work/_info")
    execute_process(
        COMMAND "${vlib}" work
        RESULT_VARIABLE result
    )

    if(NOT result STREQUAL "0")
        message(FATAL_ERROR "vlib work: ${result}")
    endif()
endif()
