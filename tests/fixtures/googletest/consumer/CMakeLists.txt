cmake_minimum_required(VERSION 3.25)
project(gtest_consumer LANGUAGES NONE)
list(APPEND CMAKE_MODULE_PATH "${NUMSIM_CMAKE_MODULES}")
# an old GoogleTest first in the search path, a usable one after it
set(CMAKE_PREFIX_PATH "${CMAKE_CURRENT_LIST_DIR}/../old" "${CMAKE_CURRENT_LIST_DIR}/../new")
include(NumSimDependency)
include(NumSimGoogleTest)
numsim_googletest()
message(STATUS "GTEST=${numsim_dependency_GTest_SOURCE} ${GTest_VERSION}")
