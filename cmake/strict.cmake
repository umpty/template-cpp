include(CheckPIESupported)
check_pie_supported()
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(MSVC)
  add_compile_options(/guard:cf)
  add_link_options(/guard:cf)
  if(CMAKE_CXX_FLAGS MATCHES "/fsanitize=address")
    cmake_path(GET CMAKE_CXX_COMPILER PARENT_PATH compiler_directory)
    set(CMAKE_TEST_LAUNCHER
        "${CMAKE_COMMAND}" -E env --modify "PATH=path_list_prepend:${compiler_directory}" --
    )
  endif()
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
  add_compile_options(
    -fstack-protector-strong
    -fstack-clash-protection
    $<$<CONFIG:Release>:-U_FORTIFY_SOURCE>
    $<$<CONFIG:Release>:-D_FORTIFY_SOURCE=3>
  )
  if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64)$")
    add_compile_options(-mbranch-protection=standard)
  else()
    add_compile_options(-fcf-protection=full)
  endif()
  add_link_options(-Wl,-z,relro -Wl,-z,now -Wl,-z,noexecstack)
else()
  add_compile_options(-fstack-protector-strong)
endif()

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
