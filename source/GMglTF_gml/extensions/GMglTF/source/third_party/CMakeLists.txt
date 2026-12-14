cmake_minimum_required(VERSION 3.18)

# =============================================================================
# third_party: cgltf and ufbx, vendored (single-file C libraries, MIT).
#
#  - third_party/cgltf: cgltf 1.15 (https://github.com/jkuhlmann/cgltf), header only; its implementation is compiled
#    in src/core/gltfx_import_gltf.cpp (CGLTF_IMPLEMENTATION).
#  - third_party/ufbx: ufbx 0.21.3 (https://github.com/ufbx/ufbx), ufbx.c + ufbx.h.
#  To update: copy the new release's files over them and change the versions in src/core/gltfx_api.cpp.
#  - ufbx.c is an OBJECT library whose objects go straight into our library (EXT_MAIN_TARGET): the shared library on
#    desktop / Android and the static library in the iOS xcframework (a separate static library would be left out of
#    the iOS .a: static libraries do not absorb the static libraries they link).
# =============================================================================

enable_language(C)
add_library(ext_third_party INTERFACE)

set(TP_DIR "${CMAKE_CURRENT_LIST_DIR}")
if(NOT EXISTS "${TP_DIR}/cgltf/cgltf.h" OR NOT EXISTS "${TP_DIR}/ufbx/ufbx.c")
  message(FATAL_ERROR "[third_party] cgltf / ufbx sources not found. Searched: ${TP_DIR}/cgltf/cgltf.h, ${TP_DIR}/ufbx/ufbx.c")
endif()

add_library(tp_ufbx OBJECT "${TP_DIR}/ufbx/ufbx.c")
set_target_properties(tp_ufbx PROPERTIES POSITION_INDEPENDENT_CODE ON C_VISIBILITY_PRESET hidden)
target_include_directories(tp_ufbx PUBLIC "${TP_DIR}/ufbx")
if(MSVC)
  target_compile_definitions(tp_ufbx PRIVATE _CRT_SECURE_NO_WARNINGS)
  target_compile_options(tp_ufbx PRIVATE /W1)
else()
  target_compile_options(tp_ufbx PRIVATE -w)
endif()

if(NOT EXT_MAIN_TARGET)
  set(EXT_MAIN_TARGET "${PROJECT_NAME}")
endif()
target_sources(${EXT_MAIN_TARGET} PRIVATE $<TARGET_OBJECTS:tp_ufbx>)
target_include_directories(ext_third_party INTERFACE "${TP_DIR}/cgltf" "${TP_DIR}/ufbx")
if(UNIX AND NOT APPLE AND NOT ANDROID)
  target_link_libraries(ext_third_party INTERFACE m pthread)
endif()
