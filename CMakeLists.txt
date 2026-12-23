cmake_minimum_required(VERSION 4.2...4.5)

set(CMAKE_OSX_DEPLOYMENT_TARGET 15.0 CACHE STRING "Oldest macOS the binaries run on")

project(
  template-cpp
  VERSION 0.1.0
  DESCRIPTION "Starting point for umpty C++ projects"
  HOMEPAGE_URL "https://github.com/umpty/template-cpp"
  LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

option(BUILD_TESTING "Build the tests" ON)

include(cmake/strict.cmake)
include(cmake/coverage.cmake)

add_library(template_cpp_core src/greet.cpp)
target_include_directories(template_cpp_core PUBLIC include)
target_link_libraries(template_cpp_core PRIVATE strict)

add_executable(template-cpp src/main.cpp)
target_link_libraries(template-cpp PRIVATE template_cpp_core strict)
install(TARGETS template-cpp)

if(BUILD_TESTING)
  enable_testing()
  add_subdirectory(tests)
endif()
