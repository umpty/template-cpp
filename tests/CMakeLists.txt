include(../cmake/testing.cmake)

add_executable(template_cpp_tests greet_test.cpp)
target_link_libraries(template_cpp_tests PRIVATE template_cpp_core GTest::gtest_main)

add_test(NAME unit COMMAND template_cpp_tests)
add_test(NAME exits_successfully COMMAND template-cpp)
add_test(NAME prints_greeting COMMAND template-cpp)
set_tests_properties(prints_greeting PROPERTIES PASS_REGULAR_EXPRESSION "^hello, world\r?\n$")

if(NOT WIN32)
  add_test(
    NAME reports_failed_output
    COMMAND sh -c "\"$1\" >&-; test $? -eq 1" sh $<TARGET_FILE:template-cpp>
  )
endif()
