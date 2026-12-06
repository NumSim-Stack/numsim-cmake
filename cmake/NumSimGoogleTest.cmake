# numsim_googletest() -- GTest::gtest / GTest::gtest_main, fetched (v1.15.2) unless
# NUMSIM_USE_INSTALLED_GTEST. An installed config can point to /usr/include while an
# older copy in /usr/local/include shadows it, so installed copies are opt-in.
option(NUMSIM_USE_INSTALLED_GTEST "Use an installed GoogleTest (1.11 or newer) instead of fetching v1.15.2" OFF)

macro(numsim_googletest)
    if(NUMSIM_USE_INSTALLED_GTEST)
        # GTEST_FLAG_SET needs 1.11; only the package config carries a version
        set(_ngt_find FIND_PACKAGE_ARGS 1.11 CONFIG)
    else()
        set(_ngt_find NO_FIND_PACKAGE)
    endif()
    numsim_dependency(GTest
        TARGET GTest::gtest
        GIT_REPOSITORY https://github.com/google/googletest.git
        GIT_TAG        v1.15.2
        ${_ngt_find}
        OPTIONS INSTALL_GTEST=OFF gtest_force_shared_crt=ON)
    unset(_ngt_find)
endmacro()
