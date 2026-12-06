set(_work ${CMAKE_CURRENT_BINARY_DIR}/work)
set(_modules ${PROJECT_SOURCE_DIR}/cmake)
set(_fixtures ${CMAKE_CURRENT_SOURCE_DIR}/fixtures)

add_test(NAME setup COMMAND ${CMAKE_COMMAND} -DWORK=${_work} -DFIXTURES=${_fixtures}
                            -P ${CMAKE_CURRENT_SOURCE_DIR}/setup.cmake)
set_tests_properties(setup PROPERTIES FIXTURES_SETUP layout)

# Each case configures the consumer with different settings and checks how
# numsim_dependency resolved depa.
function(dependency_case name expected)
    add_test(NAME dependency.${name}
             COMMAND ${CMAKE_COMMAND} -S ${_work}/devel/consumer -B ${_work}/build-${name}
                     -DNUMSIM_CMAKE_MODULES=${_modules} -DDEPA_REPOSITORY=${_work}/depa.git
                     -DDEPA_TAG=v1 ${ARGN})
    set_tests_properties(dependency.${name} PROPERTIES FIXTURES_REQUIRED layout
                         PASS_REGULAR_EXPRESSION "RESOLVED=${expected}")
endfunction()

# pinned to a commit hash on a side branch (no shallow clone possible)
add_test(NAME dependency.fetched_by_hash
         COMMAND ${CMAKE_COMMAND} -DWORK=${_work} -DMODULES=${_modules}
                 -P ${CMAKE_CURRENT_SOURCE_DIR}/fetch_by_hash.cmake)
set_tests_properties(dependency.fetched_by_hash PROPERTIES FIXTURES_REQUIRED layout
                     PASS_REGULAR_EXPRESSION "depa side branch")

# 3. sibling checkout next to the top-level project (default)
dependency_case(sibling "sibling")
# 2. explicit FETCHCONTENT_SOURCE_DIR override wins over the sibling
dependency_case(override "override" -DFETCHCONTENT_SOURCE_DIR_DEPA=${_work}/src/depa)
# 5. pinned fetch when siblings are disabled
dependency_case(fetched "fetched v1" -DNUMSIM_PREFER_SIBLINGS=OFF)
# siblings elsewhere: NUMSIM_DEVEL_DIR points to a directory without depa
dependency_case(no_sibling "fetched v1" -DNUMSIM_DEVEL_DIR=${_work})

# OPTIONS reach the subproject (DEPA_TESTS=OFF) without FORCE
add_test(NAME dependency.options
         COMMAND ${CMAKE_COMMAND} -S ${_work}/devel/consumer -B ${_work}/build-options
                 -DNUMSIM_CMAKE_MODULES=${_modules} -DDEPA_REPOSITORY=${_work}/depa.git -DDEPA_TAG=v1)
set_tests_properties(dependency.options PROPERTIES FIXTURES_REQUIRED layout
                     PASS_REGULAR_EXPRESSION "DEPA_TESTS=OFF")

# numsim_googletest: an installed GoogleTest only on request, and only from 1.11
function(googletest_case name expected)
    add_test(NAME googletest.${name}
             COMMAND ${CMAKE_COMMAND} -S ${_fixtures}/googletest/consumer
                     -B ${CMAKE_CURRENT_BINARY_DIR}/googletest-${name}
                     -DNUMSIM_CMAKE_MODULES=${_modules} ${ARGN})
    set_tests_properties(googletest.${name} PROPERTIES PASS_REGULAR_EXPRESSION "GTEST=${expected}")
endfunction()
googletest_case(fetched_by_default "fetched v1\\.15\\.2")
googletest_case(installed_version_floor "installed 1\\.15\\.2" -DNUMSIM_USE_INSTALLED_GTEST=ON)

# numsim_optimization: configure and build a fixture project with each setting. The
# fixture uses the same default compiler, which decides the expected flags.
enable_language(CXX)
function(optimization_case name expect)
    cmake_parse_arguments(ARG "FAILS" "FORBID" "OPTIONS" ${ARGN})
    list(JOIN ARG_OPTIONS "|" _options)
    add_test(NAME optimization.${name}
             COMMAND ${CMAKE_COMMAND} -DSRC=${_fixtures}/optimized
                     -DBIN=${CMAKE_CURRENT_BINARY_DIR}/optimized-${name} -DMODULES=${_modules}
                     "-DEXPECT=${expect}" "-DFORBID=${ARG_FORBID}" -DFAILS=${ARG_FAILS} "-DOPTIONS=${_options}"
                     -P ${CMAKE_CURRENT_SOURCE_DIR}/build_fixture.cmake)
endfunction()
# without a build type: Release (multi-config generators choose per build)
optimization_case(default_build_type "BUILD_TYPE=(Release|multi-config)")
optimization_case(build_type_kept "BUILD_TYPE=(Debug|multi-config)" OPTIONS -DCMAKE_BUILD_TYPE=Debug)
# None: an explicit build without optimisation flags
optimization_case(build_type_none_kept "BUILD_TYPE=(None|multi-config)" OPTIONS -DCMAKE_BUILD_TYPE=None)
optimization_case(portable_adds_nothing "CXX_FLAGS=" FORBID "numsim_optimization: NUMSIM_ARCH" OPTIONS -DNUMSIM_ARCH=portable)
optimization_case(unknown_arch_fails "expected portable, x86-64-v3 or native" FAILS OPTIONS -DNUMSIM_ARCH=avx9)
optimization_case(subproject_unchanged "SUBPROJECT_UNCHANGED" OPTIONS -DNUMSIM_VECTORIZE_REPORT=ON -DWITH_SUBPROJECT=ON)
string(TOLOWER "${CMAKE_HOST_SYSTEM_PROCESSOR}" _host_cpu)
if(_host_cpu MATCHES "^(x86_64|amd64|x64)$")
    if(CMAKE_CXX_COMPILER_ID STREQUAL "MSVC")
        optimization_case(x86_64_v3 "adds /arch:AVX2 /fp:contract \\(CXX\\)" OPTIONS -DNUMSIM_ARCH=x86-64-v3)
    else()
        optimization_case(x86_64_v3 "adds (-march=x86-64-v3|/arch:AVX2) \\(CXX\\)" OPTIONS -DNUMSIM_ARCH=x86-64-v3)
    endif()
else()
    optimization_case(x86_64_v3_needs_x86 "needs an x86-64 target" FAILS OPTIONS -DNUMSIM_ARCH=x86-64-v3)
endif()
if(MSVC)
    optimization_case(native_rejected_by_msvc "MSVC cannot target" FAILS OPTIONS -DNUMSIM_ARCH=native)
else()
    optimization_case(native "adds -m(arch|cpu)=native" OPTIONS -DNUMSIM_ARCH=native)
endif()
optimization_case(report "adds .*(-fopt-info-vec-missed|-Rpass-missed=loop-vectorize|/Qvec-report:2).* \\(CXX\\)"
                  OPTIONS -DNUMSIM_VECTORIZE_REPORT=ON)
# C gets its own flags, chosen for the C compiler
optimization_case(report_for_c "adds .*(-fopt-info-vec-missed|-Rpass-missed=loop-vectorize|/Qvec-report:2).* \\(C\\)"
                  OPTIONS -DNUMSIM_VECTORIZE_REPORT=ON)
if(APPLE)
    # a universal build has no single instruction set to tune for, but stays portable
    optimization_case(universal_needs_portable "needs one architecture" FAILS
                      OPTIONS -DTEST_OSX_ARCHS=arm64,x86_64 -DNUMSIM_ARCH=native)
    optimization_case(universal_portable "BUILD_TYPE" FORBID "numsim_optimization: NUMSIM_ARCH"
                      OPTIONS -DTEST_OSX_ARCHS=arm64,x86_64)
endif()
