## com.cmake
##
## Copyright (C) 2006-2023 Christian Schenk
## 
## This file is free software; the copyright holder gives
## unlimited permission to copy and/or distribute it, with or
## without modifications, as long as this notice is preserved.

add_definitions(
    -DUSE_LOCAL_SERVER
    -D_USRDLL
    -D_WINDLL
)

set(sessionidl_h MiKTeX${MIKTEX_MAJOR_MINOR_INT}-sessionidl.h)
set(session_idl MiKTeX${MIKTEX_MAJOR_MINOR_INT}-session.idl)

configure_file(
    ${core_source_dir}/COM/session.idl.in
    ${CMAKE_CURRENT_BINARY_DIR}/${session_idl}
)

configure_file(
    ${core_source_dir}/COM/session.rgs.in
    ${CMAKE_CURRENT_BINARY_DIR}/session.rgs
)

configure_file(
    ${core_source_dir}/COM/comSession.rgs.in
    ${CMAKE_CURRENT_BINARY_DIR}/comSession.rgs
)

set(generated_core_com_sources
    ${CMAKE_CURRENT_BINARY_DIR}/session_i.c
    ${core_binary_dir}/include/${session_tlb_name}.tlb
    ${core_binary_dir}/include/miktexidl.h
    ${core_source_dir}/COM/comSession.cpp
    ${core_source_dir}/COM/comSession.h
    ${core_source_dir}/COM/session.cpp
    ${core_source_dir}/COM/session.h
)

set(core_com_sources
    ${core_source_dir}/COM/session.def
    ${generated_core_com_sources}
)

set(generated_core_ps_sources
    ${CMAKE_CURRENT_BINARY_DIR}/dlldata.c
    ${CMAKE_CURRENT_BINARY_DIR}/session_i.c
    ${CMAKE_CURRENT_BINARY_DIR}/session_p.c
    ${core_binary_dir}/include/${sessionidl_h}
)

set(core_ps_sources
    ${core_source_dir}/shared/ps/ProxyStub.def
    ${generated_core_ps_sources}
)

if(CMAKE_SYSTEM_PROCESSOR MATCHES "AMD64")
    set(env "amd64")
else()
    set(env "arm64")
endif()

# ARM64 midl rejects /no_robust (MIDL2338). Robust stubs are the default there.
set(midl_robust_args)
if(NOT env STREQUAL "arm64")
    list(APPEND midl_robust_args /no_robust)
endif()

file(MAKE_DIRECTORY ${core_binary_dir}/include)

add_custom_command(
    OUTPUT
        ${core_binary_dir}/include/miktexidl.h
    COMMAND
        ${MIDL_EXECUTABLE}
            /nologo
            /I ${core_source_dir}/include
            /char signed
            /env ${env}
            /Oicf
            /h ${core_binary_dir}/include/miktexidl.h
            ${midl_robust_args}
            ${core_source_dir}/include/miktexidl.idl
    DEPENDS
        ${core_source_dir}/include/miktexidl.idl
    VERBATIM
)

add_custom_command(
    OUTPUT
        ${CMAKE_CURRENT_BINARY_DIR}/dlldata.c
        ${CMAKE_CURRENT_BINARY_DIR}/session_i.c
        ${CMAKE_CURRENT_BINARY_DIR}/session_p.c
        ${core_binary_dir}/include/${session_tlb_name}.tlb
        ${core_binary_dir}/include/${sessionidl_h}
    COMMAND
        ${MIDL_EXECUTABLE}
            /nologo
            /I ${core_source_dir}/include
            /char signed
            /env ${env}
            /Oicf
            /tlb ${core_binary_dir}/include/${session_tlb_name}.tlb
            /h ${core_binary_dir}/include/${sessionidl_h}
            /iid ${CMAKE_CURRENT_BINARY_DIR}/session_i.c
            /proxy ${CMAKE_CURRENT_BINARY_DIR}/session_p.c
            ${midl_robust_args}
            ${CMAKE_CURRENT_BINARY_DIR}/${session_idl}
    DEPENDS
        ${CMAKE_CURRENT_BINARY_DIR}/${session_idl}
        ${core_source_dir}/include/miktexidl.idl
    VERBATIM
)

# Generate the type-library import header (tlh) in one serialized build step:
# the sources #include it (MIKTEX_SESSION_TLH) instead of re-running #import
# themselves. Every #import re-writes the generated header in the object
# directory, and parallel compiles of translation units from the same source
# directory race on that write (fatal error C1082: Permission denied).
configure_file(
    ${core_source_dir}/shared/session-tlh-import.cpp.in
    ${CMAKE_CURRENT_BINARY_DIR}/session-tlh-import.cpp
    @ONLY
)

add_custom_command(
    OUTPUT
        ${core_binary_dir}/include/${session_tlb_name}.tlh
    COMMAND
        ${CMAKE_CXX_COMPILER} /nologo /TP /EHsc /c
            /I ${core_binary_dir}/include
            /Fo${core_binary_dir}/include/session-tlh-import.obj
            ${CMAKE_CURRENT_BINARY_DIR}/session-tlh-import.cpp
    DEPENDS
        ${core_binary_dir}/include/${session_tlb_name}.tlb
        ${CMAKE_CURRENT_BINARY_DIR}/session-tlh-import.cpp
    VERBATIM
)

list(APPEND
    generated_core_com_sources
    ${core_binary_dir}/include/${session_tlb_name}.tlh
)

add_custom_target(gen-core-com
    DEPENDS
        ${generated_core_com_sources}
        ${generated_core_ps_sources}
)

set_property(TARGET gen-core-com PROPERTY FOLDER ${MIKTEX_CURRENT_FOLDER}/gen)

source_group(COM FILES ${core_com_sources})
