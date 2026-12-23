cmake_minimum_required(VERSION 4.2)

string(REPLACE "," ";-object;" objects "${objects}")
set(report "${objects}" "-instr-profile=${profiles}/merged.profdata" "-ignore-filename-regex=${ignore}")

execute_process(
  COMMAND "${llvm_profdata}" merge -sparse "${profiles}" -o "${profiles}/merged.profdata"
  COMMAND_ERROR_IS_FATAL ANY
)
execute_process(COMMAND "${llvm_cov}" report ${report} COMMAND_ERROR_IS_FATAL ANY)
execute_process(
  COMMAND "${llvm_cov}" export -summary-only ${report}
  OUTPUT_VARIABLE summary
  COMMAND_ERROR_IS_FATAL ANY
)

string(JSON lines GET "${summary}" data 0 totals lines percent)
if(lines LESS floor)
  message(FATAL_ERROR "line coverage is ${lines} percent, the floor is ${floor} percent")
endif()
