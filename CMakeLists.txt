cmake_minimum_required(VERSION 4.2...4.5)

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

add_library(strict INTERFACE)
target_compile_definitions(
  strict
  INTERFACE
    _GLIBCXX_ASSERTIONS
    _LIBCPP_HARDENING_MODE=$<IF:$<CONFIG:Debug>,_LIBCPP_HARDENING_MODE_DEBUG,_LIBCPP_HARDENING_MODE_FAST>
    _MSVC_STL_HARDENING=1
)
if(MSVC)
  target_compile_options(
    strict
    INTERFACE
      /W4
      /permissive-
      /utf-8
      /w14242
      /w14254
      /w14263
      /w14265
      /w14287
      /w14296
      /w14311
      /w14826
      /w14905
      /w14906
      /w14928
  )
else()
  target_compile_options(
    strict
    INTERFACE
      -Wall
      -Wextra
      -Wpedantic
      -Wconversion
      -Wsign-conversion
      -Wshadow
      -Wold-style-cast
      -Wcast-align
      -Wcast-qual
      -Wnon-virtual-dtor
      -Woverloaded-virtual
      -Wnull-dereference
      -Wdouble-promotion
      -Wformat=2
      -Wimplicit-fallthrough
      -Wundef
      -Wextra-semi
  )
endif()

add_library(template_cpp src/greet.cpp)
target_include_directories(template_cpp PUBLIC include)
target_link_libraries(template_cpp PRIVATE strict)

add_executable(template-cpp src/main.cpp)
target_link_libraries(template-cpp PRIVATE template_cpp strict)
install(TARGETS template-cpp)

if(BUILD_TESTING)
  enable_testing()
  add_subdirectory(tests)
endif()
