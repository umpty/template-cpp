file(WRITE "${CMAKE_BINARY_DIR}/dependencies.txt" "")

function(record_dependency method name)
  cmake_parse_arguments(PARSE_ARGV 2 dependency "" "GIT_REPOSITORY;GIT_TAG;SOURCE_DIR" "")
  string(LENGTH "${dependency_GIT_TAG}" length)
  if(NOT dependency_GIT_REPOSITORY
     OR NOT dependency_GIT_TAG MATCHES "^[0-9a-f]+$"
     OR NOT length MATCHES "^(40|64)$"
  )
    message(FATAL_ERROR "${name} needs a GIT_REPOSITORY and a GIT_TAG that is a full commit hash")
  endif()
  file(APPEND "${CMAKE_BINARY_DIR}/dependencies.txt"
       "${name} ${dependency_GIT_REPOSITORY} ${dependency_GIT_TAG} ${dependency_SOURCE_DIR}\n"
  )
endfunction()

cmake_language(
  SET_DEPENDENCY_PROVIDER record_dependency
  SUPPORTED_METHODS FETCHCONTENT_MAKEAVAILABLE_SERIAL
)
