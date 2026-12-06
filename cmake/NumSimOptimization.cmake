# numsim_optimization() -- build settings of the performance-critical NumSim libraries.
# Call it from the top-level project, after project() and before the dependencies are
# added; in a subproject it does nothing, so the top-level project decides.
#
# - A single-config build without a build type becomes Release. CMake's empty build type
#   compiles without optimisation, so no loop is vectorized.
# - NUMSIM_ARCH is the instruction set the compiler vectorizes for:
#     portable   the platform baseline (SSE2 on x86-64, NEON on ARM64); runs on every CPU
#     x86-64-v3  AVX2 and FMA, x86-64 CPUs since about 2015 (MSVC: /arch:AVX2)
#     native     the build machine's CPU; the binaries may not start on other machines
# - NUMSIM_VECTORIZE_REPORT prints the loops the compiler did not vectorize (verbose).
#
# The flags go to CMAKE_C_FLAGS and CMAKE_CXX_FLAGS of the caller, so every target and
# every dependency added afterwards is compiled for the same instruction set.
include_guard(GLOBAL)

set(NUMSIM_ARCH "portable" CACHE STRING "Instruction set to vectorize for: portable, x86-64-v3 or native")
set_property(CACHE NUMSIM_ARCH PROPERTY STRINGS portable x86-64-v3 native)
option(NUMSIM_VECTORIZE_REPORT "Report the loops the compiler did not vectorize" OFF)

function(numsim_optimization)
    if(NOT PROJECT_IS_TOP_LEVEL)
        return()
    endif()

    get_property(_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
    if(NOT _multi_config AND NOT CMAKE_BUILD_TYPE)
        message(STATUS "numsim_optimization: no build type given, building Release")
        set(CMAKE_BUILD_TYPE Release CACHE STRING
            "Build type: Debug, Release, RelWithDebInfo or MinSizeRel" FORCE)
    endif()

    string(TOLOWER "${CMAKE_SYSTEM_PROCESSOR}" _cpu)
    set(_x86 FALSE)
    if(_cpu MATCHES "^(x86_64|amd64|x64)$")
        set(_x86 TRUE)
    endif()

    set(_flags "")
    if(NUMSIM_ARCH STREQUAL "portable")
    elseif(NUMSIM_ARCH STREQUAL "x86-64-v3")
        if(NOT _x86)
            message(FATAL_ERROR "NUMSIM_ARCH=x86-64-v3 needs an x86-64 target, not ${CMAKE_SYSTEM_PROCESSOR}")
        endif()
        if(MSVC)
            set(_flags "/arch:AVX2")
        else()
            set(_flags "-march=x86-64-v3")
        endif()
    elseif(NUMSIM_ARCH STREQUAL "native")
        if(MSVC)
            message(FATAL_ERROR "MSVC cannot target the build machine's CPU; use NUMSIM_ARCH=x86-64-v3")
        elseif(_x86)
            set(_flags "-march=native")
        else()
            set(_flags "-mcpu=native")
        endif()
    else()
        message(FATAL_ERROR "NUMSIM_ARCH=${NUMSIM_ARCH}: expected portable, x86-64-v3 or native")
    endif()

    if(NUMSIM_VECTORIZE_REPORT)
        if(MSVC)
            string(APPEND _flags " /Qvec-report:2")
        elseif(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
            string(APPEND _flags " -fopt-info-vec-missed")
        else()
            string(APPEND _flags " -Rpass-missed=loop-vectorize -Rpass-analysis=loop-vectorize")
        endif()
    endif()

    string(STRIP "${_flags}" _flags)
    if(_flags)
        message(STATUS "numsim_optimization: NUMSIM_ARCH=${NUMSIM_ARCH} adds ${_flags}")
        foreach(_lang C CXX)
            set(CMAKE_${_lang}_FLAGS "${CMAKE_${_lang}_FLAGS} ${_flags}" PARENT_SCOPE)
        endforeach()
    endif()
endfunction()
