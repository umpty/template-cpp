cmake_minimum_required(VERSION 4.2...4.5)

set(CMAKE_OSX_DEPLOYMENT_TARGET 15.0 CACHE STRING "Oldest macOS the binaries run on")

project(
  template-cpp
  VERSION 0.1.0
  DESCRIPTION "Starting point for umpty C++ projects"
  HOMEPAGE_URL "https://github.com/umpty/template-cpp"
  LANGUAGES CXX
)

option(BUILD_TESTING "Build the tests" ${PROJECT_IS_TOP_LEVEL})

include(cmake/strict.cmake)

add_library(template_cpp_core src/greet.cpp)
target_sources(
  template_cpp_core
  PUBLIC FILE_SET HEADERS BASE_DIRS include FILES include/template_cpp/greet.hpp
)

add_executable(template-cpp src/main.cpp)
target_link_libraries(template-cpp PRIVATE template_cpp_core)
target_compile_definitions(template-cpp PRIVATE PROGRAM_VERSION="${PROJECT_VERSION}")
install(TARGETS template-cpp)

if(BUILD_TESTING)
  enable_testing()
  add_subdirectory(tests)
endif()
