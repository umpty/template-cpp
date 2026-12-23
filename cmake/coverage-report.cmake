cmake_minimum_required(VERSION 4.2)

string(REPLACE "," ";-object;" objects "${objects}")
string(REGEX REPLACE "([][+.*()^$?|{}\\\\])" "\\\\\\1" ignore "${ignore}")
string(REPLACE "," "|" ignore "${ignore}")
set(report "${objects}" "-instr-profile=${profiles}.profdata" "-ignore-filename-regex=^(${ignore})/")

execute_process(
  COMMAND "${llvm_profdata}" merge -sparse "${profiles}" -o "${profiles}.profdata"
  COMMAND_ERROR_IS_FATAL ANY
)
execute_process(COMMAND "${llvm_cov}" report ${report} COMMAND_ERROR_IS_FATAL ANY)
execute_process(
  COMMAND "${llvm_cov}" export -summary-only ${report}
  OUTPUT_VARIABLE summary
  COMMAND_ERROR_IS_FATAL ANY
)

set(floor 90)
if(DEFINED ENV{COVERAGE})
  set(floor "$ENV{COVERAGE}")
endif()

string(JSON lines GET "${summary}" data 0 totals lines percent)
if(lines LESS floor)
  message(FATAL_ERROR "line coverage is ${lines} percent, the floor is ${floor} percent")
endif()
