include(../cmake/testing.cmake)

add_executable(template_cpp_tests greet_test.cpp)
target_link_libraries(template_cpp_tests PRIVATE template_cpp_core GTest::gtest_main)

add_test(NAME unit COMMAND template_cpp_tests)
add_test(NAME exits_successfully COMMAND template-cpp)
add_test(NAME prints_greeting COMMAND template-cpp)
set_tests_properties(prints_greeting PROPERTIES PASS_REGULAR_EXPRESSION "^hello, world\r?\n$")

function(expect name expected)
  add_test(NAME ${name} COMMAND template-cpp ${ARGN})
  set_tests_properties(${name} PROPERTIES PASS_REGULAR_EXPRESSION "${expected}")
endfunction()

expect(greets_name "^hello, umpty\r?\n$" umpty)
expect(prints_version "^${PROJECT_VERSION}\r?\n$" --version)
expect(prints_help "^usage: " --help)
expect(ends_options "^hello, -x\r?\n$" -- -x)
expect(helps_whatever_follows "^usage: " --help extra)
expect(refuses_option "unexpected argument --nope" --nope)
expect(refuses_argument "unexpected argument two" one two)

if(NOT WIN32)
  add_test(
    NAME reports_wrong_usage
    COMMAND sh -c "\"$1\" --nope 2> /dev/null; test $? -eq 2" sh $<TARGET_FILE:template-cpp>
  )
  add_test(
    NAME reports_failed_output
    COMMAND sh -c "\"$1\" >&-; test $? -eq 1" sh $<TARGET_FILE:template-cpp>
  )
endif()
