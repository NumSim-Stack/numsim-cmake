if(NOT TARGET GTest::gtest)
    add_library(GTest::gtest INTERFACE IMPORTED)
    add_library(GTest::gtest_main INTERFACE IMPORTED)
endif()
