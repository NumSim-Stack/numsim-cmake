# cmake -DSRC=<dir> -DBIN=<dir> -DMODULES=<dir> -DEXPECT=<regex> [-DFORBID=<regex>] [-DFAILS=ON]
#       [-DOPTIONS=a|b] -P build_fixture.cmake
# Configures and builds a fixture project. The configure output must match EXPECT and must
# not match FORBID; with
# FAILS the configure step must fail, otherwise configure and build must both succeed.
string(REPLACE "|" ";" OPTIONS "${OPTIONS}")
file(REMOVE_RECURSE "${BIN}")
execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC} -B ${BIN} -DNUMSIM_CMAKE_MODULES=${MODULES} ${OPTIONS}
                OUTPUT_VARIABLE _out ERROR_VARIABLE _err RESULT_VARIABLE _rc)
message("${_out}${_err}")
if(NOT "${_out}${_err}" MATCHES "${EXPECT}")
    message(FATAL_ERROR "configure output does not match: ${EXPECT}")
endif()
if(FORBID AND "${_out}${_err}" MATCHES "${FORBID}")
    message(FATAL_ERROR "configure output matches: ${FORBID}")
endif()
if(FAILS)
    if(_rc EQUAL 0)
        message(FATAL_ERROR "configure succeeded, expected a failure")
    endif()
    return()
endif()
if(NOT _rc EQUAL 0)
    message(FATAL_ERROR "configure failed (${_rc})")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} --build ${BIN} RESULT_VARIABLE _rc)
if(NOT _rc EQUAL 0)
    message(FATAL_ERROR "build failed (${_rc})")
endif()
