cmake_minimum_required(VERSION 4.2)

foreach(name IN ITEMS LLVM_COV LLVM_PROFDATA BUILD FLOOR)
  if(NOT ${name})
    message(FATAL_ERROR "${name} is not set")
  endif()
endforeach()

cmake_path(ABSOLUTE_PATH BUILD NORMALIZE)
file(STRINGS "${BUILD}/CMakeCache.txt" source REGEX "^CMAKE_HOME_DIRECTORY:INTERNAL=")
string(REGEX REPLACE "^[^=]*=" "" source "${source}")

file(STRINGS "${BUILD}/coverage-objects.txt" objects)
list(TRANSFORM objects REPLACE "(.+)" "\"-object=\\1\"" OUTPUT_VARIABLE arguments)
list(JOIN arguments "\n" arguments)
file(WRITE "${BUILD}/coverage-arguments.txt" "${arguments}\n")
set(profile "${BUILD}/profiles.profdata")
string(REGEX REPLACE "([][+.*()^$?|{}\\\\])" "\\\\\\1" build_pattern "${BUILD}")
string(REGEX REPLACE "([][+.*()^$?|{}\\\\])" "\\\\\\1" source_pattern "${source}")
set(report
    "@${BUILD}/coverage-arguments.txt" "-instr-profile=${profile}"
    "-ignore-filename-regex=^(${build_pattern}/|${source_pattern}/(.*/)?(tests|fuzz|benchmarks)/)"
)

execute_process(
  COMMAND "${LLVM_PROFDATA}" merge -sparse "${BUILD}/profiles" -o "${profile}"
  COMMAND_ERROR_IS_FATAL ANY
)
execute_process(COMMAND "${LLVM_COV}" report ${report} COMMAND_ERROR_IS_FATAL ANY)
execute_process(
  COMMAND "${LLVM_COV}" export -summary-only ${report}
  OUTPUT_VARIABLE summary
  COMMAND_ERROR_IS_FATAL ANY
)

string(JSON count GET "${summary}" data 0 totals lines count)
string(JSON percent GET "${summary}" data 0 totals lines percent)
if(count EQUAL 0)
  message(FATAL_ERROR "no line of the project was measured")
endif()
if(percent LESS FLOOR)
  message(FATAL_ERROR "line coverage is ${percent} percent, the floor is ${FLOOR} percent")
endif()
