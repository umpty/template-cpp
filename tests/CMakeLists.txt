include(FetchContent)

FetchContent_Declare(
  googletest
  GIT_REPOSITORY https://github.com/google/googletest.git
  GIT_TAG 063de7e9578f82b369302001269680b4b1553359
  SYSTEM
  EXCLUDE_FROM_ALL
)

block()
  set(CMAKE_COMPILE_WARNING_AS_ERROR OFF)
  set(INSTALL_GTEST OFF)
  FetchContent_MakeAvailable(googletest)
endblock()

add_executable(template_cpp_tests greet_test.cpp)
target_link_libraries(template_cpp_tests PRIVATE template_cpp strict GTest::gtest_main)

add_test(NAME unit COMMAND template_cpp_tests)
add_test(NAME exits_successfully COMMAND template-cpp)
add_test(NAME prints_greeting COMMAND template-cpp)
set_tests_properties(prints_greeting PROPERTIES PASS_REGULAR_EXPRESSION "^hello, world\r?\n$")

if(MSVC)
  cmake_path(GET CMAKE_CXX_COMPILER PARENT_PATH compiler_directory)
  set_tests_properties(
    unit exits_successfully prints_greeting
    PROPERTIES ENVIRONMENT_MODIFICATION "PATH=path_list_prepend:${compiler_directory}"
  )
endif()

if(CMAKE_CXX_FLAGS MATCHES "-fcoverage-mapping")
  if(CMAKE_CXX_COMPILER_ID STREQUAL "AppleClang")
    execute_process(
      COMMAND xcrun --find llvm-cov
      OUTPUT_VARIABLE llvm_directory
      OUTPUT_STRIP_TRAILING_WHITESPACE
      COMMAND_ERROR_IS_FATAL ANY
    )
  else()
    set(llvm_directory "${CMAKE_CXX_COMPILER}")
  endif()
  cmake_path(GET llvm_directory PARENT_PATH llvm_directory)
  find_program(LLVM_COV llvm-cov HINTS "${llvm_directory}" NO_DEFAULT_PATH REQUIRED)
  find_program(LLVM_PROFDATA llvm-profdata HINTS "${llvm_directory}" NO_DEFAULT_PATH REQUIRED)
  add_custom_target(
    coverage
    COMMAND
      "${CMAKE_COMMAND}" -D "llvm_cov=${LLVM_COV}" -D "llvm_profdata=${LLVM_PROFDATA}"
      -D "profiles=${PROJECT_BINARY_DIR}/profiles"
      -D "ignore=${PROJECT_BINARY_DIR}/|${CMAKE_CURRENT_SOURCE_DIR}/"
      -D "objects=$<TARGET_FILE:template-cpp>,$<TARGET_FILE:template_cpp_tests>" -D floor=90 -P
      "${PROJECT_SOURCE_DIR}/cmake/coverage.cmake"
    VERBATIM
  )
endif()
