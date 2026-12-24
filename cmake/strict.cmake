set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_SCAN_FOR_MODULES OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

include(CheckPIESupported)
check_pie_supported()

set(SANITIZE "" CACHE STRING "Sanitizers to build everything with")
option(MEASURE_COVERAGE "Measure line coverage of the tests" OFF)
option(STRICT "Fail on warnings and on source files that no target lists" OFF)

set(clang "$<CXX_COMPILER_ID:Clang,AppleClang>")
set(optimized "$<NOT:$<CONFIG:Debug>>")

if(SANITIZE AND MSVC)
  add_compile_options("/fsanitize=${SANITIZE}")
  if(SANITIZE STREQUAL "address")
    cmake_path(GET CMAKE_CXX_COMPILER PARENT_PATH compiler_directory)
    set(CMAKE_TEST_LAUNCHER
        "${CMAKE_COMMAND}" -E env --modify "PATH=path_list_prepend:${compiler_directory}" --
    )
  endif()
elseif(SANITIZE)
  add_compile_options(
    "-fsanitize=${SANITIZE}" -fno-sanitize-recover=all -fno-omit-frame-pointer
    "$<${clang}:-ftrivial-auto-var-init=pattern>"
  )
  add_link_options("-fsanitize=${SANITIZE}")
endif()

if(MEASURE_COVERAGE)
  add_compile_options(-fprofile-instr-generate -fcoverage-mapping)
  add_link_options(-fprofile-instr-generate)
endif()

add_compile_definitions(
  "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:_GLIBCXX_ASSERTIONS>"
  "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:_LIBCPP_HARDENING_MODE=$<IF:$<CONFIG:Debug>,_LIBCPP_HARDENING_MODE_DEBUG,_LIBCPP_HARDENING_MODE_FAST>>"
  "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:_MSVC_STL_HARDENING=1>"
)

if(MSVC)
  add_compile_options(/guard:cf)
  add_link_options(/guard:cf)
  if(CMAKE_CXX_COMPILER_ARCHITECTURE_ID STREQUAL "x64")
    add_compile_options("$<${optimized}:/guard:ehcont>")
    add_link_options("$<${optimized}:/guard:ehcont>" "$<${optimized}:/CETCOMPAT>")
  endif()
else()
  add_compile_options(
    -fstack-protector-strong
    -fstrict-flex-arrays=3
    "$<${optimized}:-fno-delete-null-pointer-checks>"
    "$<${optimized}:-fno-strict-aliasing>"
    "$<${optimized}:-fno-strict-overflow>"
    "$<${optimized}:-ftrivial-auto-var-init=zero>"
    "$<${optimized}:-fzero-call-used-regs=used-gpr>"
    "$<${optimized}:-ffile-prefix-map=${PROJECT_SOURCE_DIR}=.>"
  )
endif()

if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
  add_compile_options(
    -fstack-clash-protection
    "$<${optimized}:-U_FORTIFY_SOURCE>"
    "$<${optimized}:-D_FORTIFY_SOURCE=3>"
  )
  if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64)$")
    add_compile_options(-mbranch-protection=standard)
  elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64)$")
    add_compile_options(-fcf-protection=full)
  endif()
  add_link_options(
    -Wl,-z,relro -Wl,-z,now -Wl,-z,noexecstack -Wl,--as-needed -Wl,--no-copy-dt-needed-entries
  )
endif()

if(MSVC)
  set(warnings
      /W4
      /WX-
      /permissive-
      /sdl
      /utf-8
      /Zc:__cplusplus
      /Zc:preprocessor
      /external:anglebrackets
      /external:W0
      /wd5030
      /w14062
      /w14242
      /w14254
      /w14263
      /w14265
      /w14287
      /w14296
      /w14311
      /w14365
      /w14545
      /w14546
      /w14547
      /w14549
      /w14555
      /w14826
      /w14905
      /w14906
      /w14928
  )
  if(STRICT)
    list(APPEND warnings /analyze /analyze:external- /wd6326)
  endif()
else()
  set(warnings
      -Wall
      -Wextra
      -Wpedantic
      -Wcast-align
      -Wcast-qual
      -Wconversion
      -Wdate-time
      -Wdouble-promotion
      -Wformat=2
      -Werror=format-security
      -Wimplicit-fallthrough
      -Wnull-dereference
      -Wshadow
      -Wsign-conversion
      -Wundef
      "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:-Wextra-semi>"
      "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:-Wnon-virtual-dtor>"
      "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:-Wold-style-cast>"
      "$<$<COMPILE_LANGUAGE:CXX,OBJCXX>:-Woverloaded-virtual>"
  )
  if(CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    list(
      APPEND
      warnings
      -Wcomma
      -Wconditional-uninitialized
      -Wextra-semi-stmt
      -Wfunction-effects
      -Wheader-hygiene
      -Wloop-analysis
      -Wmissing-prototypes
      -Wshadow-all
      -Wthread-safety
      -Wunreachable-code-aggressive
    )
  elseif(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    list(
      APPEND
      warnings
      -Wbidi-chars=any
      -Wduplicated-branches
      -Wduplicated-cond
      -Wlogical-op
      -Wmissing-declarations
      -Wno-attributes=clang::
      -Wtrampolines
    )
  endif()
endif()
set(STRICT_WARNINGS "${warnings}")

function(collect_targets directory result)
  get_property(found DIRECTORY "${directory}" PROPERTY BUILDSYSTEM_TARGETS)
  get_property(children DIRECTORY "${directory}" PROPERTY SUBDIRECTORIES)
  foreach(child IN LISTS children)
    cmake_path(IS_PREFIX PROJECT_SOURCE_DIR "${child}" NORMALIZE in_source)
    cmake_path(IS_PREFIX PROJECT_BINARY_DIR "${child}" NORMALIZE in_binary)
    if(in_source AND NOT in_binary)
      collect_targets("${child}" nested)
      list(APPEND found ${nested})
    endif()
  endforeach()
  set(${result} "${found}" PARENT_SCOPE)
endfunction()

function(list_files target result)
  get_target_property(directory ${target} SOURCE_DIR)
  get_target_property(files ${target} SOURCES)
  foreach(kind IN ITEMS HEADER CXX_MODULE)
    get_target_property(own ${target} ${kind}_SETS)
    get_target_property(exposed ${target} INTERFACE_${kind}_SETS)
    set(names ${own} ${exposed})
    list(REMOVE_DUPLICATES names)
    foreach(name IN LISTS names)
      if(NOT name MATCHES "-NOTFOUND$")
        get_target_property(members ${target} ${kind}_SET_${name})
        list(APPEND files ${members})
      endif()
    endforeach()
  endforeach()
  list(FILTER files EXCLUDE REGEX "(\\$<|-NOTFOUND$)")
  list(TRANSFORM files STRIP)
  set(absolute)
  foreach(file IN LISTS files)
    cmake_path(ABSOLUTE_PATH file BASE_DIRECTORY "${directory}" NORMALIZE)
    list(APPEND absolute "${file}")
  endforeach()
  list(REMOVE_DUPLICATES absolute)
  set(${result} "${absolute}" PARENT_SCOPE)
endfunction()

function(compile_headers target result)
  list_files(${target} headers)
  list(FILTER headers INCLUDE REGEX "\\.(h|hh|hpp|hxx)$")
  set(sources)
  foreach(header IN LISTS headers)
    cmake_path(RELATIVE_PATH header BASE_DIRECTORY "${PROJECT_SOURCE_DIR}" OUTPUT_VARIABLE name)
    set(source "${PROJECT_BINARY_DIR}/headers/${name}.cpp")
    file(CONFIGURE OUTPUT "${source}" CONTENT "#include \"${header}\"\n" @ONLY)
    list(APPEND sources "${source}")
  endforeach()
  get_target_property(type ${target} TYPE)
  if(sources AND type STREQUAL "INTERFACE_LIBRARY")
    add_library(${target}_headers OBJECT ${sources})
    target_link_libraries(${target}_headers PRIVATE ${target})
    set(target ${target}_headers)
  elseif(sources)
    target_sources(${target} PRIVATE ${sources})
  endif()
  set(${result} ${target} PARENT_SCOPE)
endfunction()

function(check_sources)
  execute_process(
    COMMAND git ls-files --cached --others --exclude-standard
    WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}"
    OUTPUT_VARIABLE tracked
    OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY
  )
  string(REPLACE "\n" ";" tracked "${tracked}")
  list(FILTER tracked INCLUDE REGEX "\\.(c|cc|cpp|cppm|cxx|h|hh|hpp|hxx|ixx|m|mm)$")
  foreach(file IN LISTS tracked)
    cmake_path(ABSOLUTE_PATH file BASE_DIRECTORY "${PROJECT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE path)
    if(EXISTS "${path}" AND NOT path IN_LIST ARGN)
      message(SEND_ERROR "${file} belongs to no target")
    endif()
  endforeach()
endfunction()

function(finish_project)
  collect_targets("${PROJECT_SOURCE_DIR}" targets)

  if(STRICT)
    get_property(listed GLOBAL PROPERTY SOURCES_BUILT_ELSEWHERE)
    foreach(target IN LISTS targets)
      list_files(${target} files)
      list(APPEND listed ${files})
    endforeach()
    check_sources(${listed})
    foreach(target IN LISTS targets)
      compile_headers(${target} compiled)
      list(APPEND targets ${compiled})
    endforeach()
    list(REMOVE_DUPLICATES targets)
  endif()

  file(MAKE_DIRECTORY "${PROJECT_BINARY_DIR}/maps")
  set(kind library)
  set(objects)
  foreach(target IN LISTS targets)
    get_target_property(type ${target} TYPE)
    if(type STREQUAL "EXECUTABLE")
      set(kind application)
    endif()
    if(type MATCHES "^(UTILITY|INTERFACE_LIBRARY)$")
      continue()
    endif()
    if(NOT STRICT AND NOT MSVC AND type MATCHES "^(EXECUTABLE|SHARED_LIBRARY|MODULE_LIBRARY)$")
      target_link_options(
        ${target} PRIVATE
        "LINKER:$<IF:$<PLATFORM_ID:Darwin>,-map$<COMMA>,-Map=>${PROJECT_BINARY_DIR}/maps/$<TARGET_FILE_NAME:${target}>"
      )
    endif()
    target_compile_options(${target} PRIVATE ${STRICT_WARNINGS})
    set_target_properties(${target} PROPERTIES COMPILE_WARNING_AS_ERROR ${STRICT})
    list(APPEND objects "$<JOIN:$<TARGET_OBJECTS:${target}>,\n>")
  endforeach()

  set(PROJECT_KIND ${kind} CACHE INTERNAL "What the bill of materials calls this project")

  if(MEASURE_COVERAGE)
    list(JOIN objects "\n" objects)
    file(GENERATE OUTPUT "${PROJECT_BINARY_DIR}/coverage-objects.txt" CONTENT "${objects}\n")
  endif()
endfunction()

function(built_elsewhere)
  foreach(file IN LISTS ARGN)
    cmake_path(ABSOLUTE_PATH file BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE)
    set_property(GLOBAL APPEND PROPERTY SOURCES_BUILT_ELSEWHERE "${file}")
  endforeach()
endfunction()

if(PROJECT_IS_TOP_LEVEL)
  cmake_language(DEFER DIRECTORY "${PROJECT_SOURCE_DIR}" CALL finish_project)
endif()
