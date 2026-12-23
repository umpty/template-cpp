include(FetchContent)

FetchContent_Declare(
  googletest
  GIT_REPOSITORY https://github.com/google/googletest.git
  GIT_TAG 063de7e9578f82b369302001269680b4b1553359
  SYSTEM
  EXCLUDE_FROM_ALL
)

set(INSTALL_GTEST OFF)
FetchContent_MakeAvailable(googletest)

function(add_fuzz_test target)
  cmake_parse_arguments(PARSE_ARGV 1 fuzz "" "CORPUS" "SOURCES;LIBRARIES")
  if(NOT CMAKE_CXX_COMPILER_ID STREQUAL "Clang" OR NOT SANITIZE MATCHES "address")
    built_elsewhere(${fuzz_SOURCES})
    return()
  endif()
  add_executable(${target} ${fuzz_SOURCES})
  target_link_libraries(${target} PRIVATE ${fuzz_LIBRARIES})
  set_source_files_properties(
    ${fuzz_SOURCES} PROPERTIES COMPILE_OPTIONS "-fsanitize=fuzzer-no-link;-Wno-missing-prototypes"
  )
  target_link_options(${target} PRIVATE -fsanitize=fuzzer)
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    target_link_options(${target} PRIVATE LINKER:-lstdc++)
  endif()
  set_target_properties(${target} PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${PROJECT_BINARY_DIR}/fuzzers")
  cmake_path(ABSOLUTE_PATH fuzz_CORPUS NORMALIZE)
  add_test(NAME ${target} COMMAND ${target} -runs=0 "${fuzz_CORPUS}")
endfunction()
