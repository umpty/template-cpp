function(add_coverage_target)
  cmake_parse_arguments(PARSE_ARGV 0 coverage "" "FLOOR" "TARGETS;IGNORE")
  if(NOT CMAKE_CXX_FLAGS MATCHES "-fcoverage-mapping")
    return()
  endif()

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

  list(TRANSFORM coverage_TARGETS REPLACE "(.+)" "$<TARGET_FILE:\\1>" OUTPUT_VARIABLE objects)
  list(JOIN objects "," objects)
  list(JOIN coverage_IGNORE "," ignore)
  add_custom_target(
    coverage
    COMMAND
      "${CMAKE_COMMAND}" -D "llvm_cov=${LLVM_COV}" -D "llvm_profdata=${LLVM_PROFDATA}"
      -D "profiles=${PROJECT_BINARY_DIR}/profiles" -D "objects=${objects}"
      -D "ignore=${PROJECT_BINARY_DIR},${ignore}" -D "floor=${coverage_FLOOR}" -P
      "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/coverage-report.cmake"
    VERBATIM
  )
endfunction()
