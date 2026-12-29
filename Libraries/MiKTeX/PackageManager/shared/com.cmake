## CMakeLists.txt                                       -*- CMake -*-
##
## Copyright (C) 2006-2020 Christian Schenk
## 
## This file is free software; you can redistribute it and/or modify
## it under the terms of the GNU General Public License as published
## by the Free Software Foundation; either version 2, or (at your
## option) any later version.
## 
## This file is distributed in the hope that it will be useful, but
## WITHOUT ANY WARRANTY; without even the implied warranty of
## MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
## General Public License for more details.
## 
## You should have received a copy of the GNU General Public License
## along with this file; if not, write to the Free Software
## Foundation, 59 Temple Place - Suite 330, Boston, MA 02111-1307,
## USA.

add_definitions(
  -DUSE_LOCAL_SERVER
  -D_USRDLL
  -D_WINDLL
)

set(mpmidl_h MiKTeX${MIKTEX_MAJOR_MINOR_INT}-packagemanageridl.h)
set(mpm_idl MiKTeX${MIKTEX_MAJOR_MINOR_INT}-packagemanager.idl)

configure_file(
  ${mpm_source_dir}/COM/mpm.idl.in
  ${CMAKE_CURRENT_BINARY_DIR}/${mpm_idl}
)

configure_file(
  ${mpm_source_dir}/COM/mpm.rgs.in
  ${CMAKE_CURRENT_BINARY_DIR}/mpm.rgs
)

configure_file(
  ${mpm_source_dir}/COM/import.h.cmake
  ${mpm_binary_dir}/COM/import.h
)

configure_file(
  ${mpm_source_dir}/COM/comPackageManager.rgs.in
  ${CMAKE_CURRENT_BINARY_DIR}/comPackageManager.rgs
)

set(generated_mpm_com_sources
  ${CMAKE_CURRENT_BINARY_DIR}/mpm_i.c
  ${mpm_binary_dir}/include/${mpm_tlb_name}.tlb
)

set(mpm_com_sources
  ${generated_mpm_com_sources}
  ${mpm_binary_dir}/COM/import.h
  ${mpm_source_dir}/COM/com-internal.h
  ${mpm_source_dir}/COM/comPackageInstaller.cpp
  ${mpm_source_dir}/COM/comPackageInstaller.h
  ${mpm_source_dir}/COM/comPackageIterator.cpp
  ${mpm_source_dir}/COM/comPackageIterator.h
  ${mpm_source_dir}/COM/comPackageManager.cpp
  ${mpm_source_dir}/COM/comPackageManager.h
  ${mpm_source_dir}/COM/mpm.cpp
  ${mpm_source_dir}/COM/mpm.def
)

set(generated_mpm_ps_sources
  ${CMAKE_CURRENT_BINARY_DIR}/dlldata.c
  ${CMAKE_CURRENT_BINARY_DIR}/mpm_i.c
  ${CMAKE_CURRENT_BINARY_DIR}/mpm_p.c
  ${mpm_binary_dir}/include/${mpmidl_h}
)

set(mpm_ps_sources
  ${mpm_source_dir}/shared/ps/ProxyStub.def
  ${generated_mpm_ps_sources}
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

file(MAKE_DIRECTORY ${mpm_binary_dir}/include)

add_custom_command(
  OUTPUT
    ${CMAKE_CURRENT_BINARY_DIR}/dlldata.c
    ${CMAKE_CURRENT_BINARY_DIR}/mpm_i.c
    ${CMAKE_CURRENT_BINARY_DIR}/mpm_p.c
    ${mpm_binary_dir}/include/${mpm_tlb_name}.tlb
    ${mpm_binary_dir}/include/${mpmidl_h}
  COMMAND
    ${MIDL_EXECUTABLE}
    /nologo
    /I ${CMAKE_SOURCE_DIR}/${MIKTEX_REL_CORE_DIR}/include
    /char signed
    /env ${env}
    /Oicf
    /tlb ${mpm_binary_dir}/include/${mpm_tlb_name}.tlb
    /h ${mpm_binary_dir}/include/${mpmidl_h}
    /iid ${CMAKE_CURRENT_BINARY_DIR}/mpm_i.c
    /proxy ${CMAKE_CURRENT_BINARY_DIR}/mpm_p.c
    ${midl_robust_args}
    ${CMAKE_CURRENT_BINARY_DIR}/${mpm_idl}
  DEPENDS
    ${CMAKE_CURRENT_BINARY_DIR}/${mpm_idl}
  VERBATIM
)

# Generate the type-library import header (tlh) in one serialized build step:
# COM/import.h #includes it instead of re-running #import. Every #import
# re-writes the generated header in the object directory, and parallel
# compiles of translation units from the same source directory race on that
# write (fatal error C1082: Permission denied).
configure_file(
  ${mpm_source_dir}/shared/mpm-tlh-import.cpp.in
  ${CMAKE_CURRENT_BINARY_DIR}/mpm-tlh-import.cpp
  @ONLY
)

add_custom_command(
  OUTPUT
    ${mpm_binary_dir}/COM/${mpm_tlb_name}.tlh
  COMMAND
    ${CMAKE_CXX_COMPILER} /nologo /TP /EHsc /c
      /I ${mpm_binary_dir}/include
      /Fo${mpm_binary_dir}/COM/mpm-tlh-import.obj
      ${CMAKE_CURRENT_BINARY_DIR}/mpm-tlh-import.cpp
  DEPENDS
    ${mpm_binary_dir}/include/${mpm_tlb_name}.tlb
    ${CMAKE_CURRENT_BINARY_DIR}/mpm-tlh-import.cpp
  VERBATIM
)

list(APPEND
  generated_mpm_com_sources
  ${mpm_binary_dir}/COM/${mpm_tlb_name}.tlh
)

add_custom_target(gen-mpm-com
  DEPENDS
    ${generated_mpm_com_sources}
    ${generated_mpm_ps_sources}
)

set_property(TARGET gen-mpm-com PROPERTY FOLDER ${MIKTEX_CURRENT_FOLDER})

source_group(COM FILES ${mpm_com_sources})
