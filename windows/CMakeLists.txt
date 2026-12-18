# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(luyu LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "luyu")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd4100)
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# === Bundled on-device AI runtime (llama.cpp b13465, CPU) ===
# 与 sherpa-onnx 的 onnxruntime.dll 分开：这里只随包分发 llama.cpp 的 CPU 运行时，
# 全部放在 luyu.exe 同目录，由 lib/ai 通过 Dart FFI 按 <exeDir>/llama.dll 打开。
# 二进制不直接入库：开发/CI 先运行 `python tools/fetch_ai_runtime.py`
# 校验并解压到 windows/ai_runtime/win-x64/（只取核心 DLL 与许可证）。
set(LUYO_AI_RUNTIME_DIR "${CMAKE_CURRENT_SOURCE_DIR}/ai_runtime/win-x64")
set(LUYO_AI_REQUIRED_DLLS
  "llama.dll"
  "ggml.dll"
  "ggml-base.dll"
  "libomp.dll"
)
set(LUYO_AI_RUNTIME_DLLS "")
foreach(LUYO_AI_REQUIRED IN LISTS LUYO_AI_REQUIRED_DLLS)
  set(LUYO_AI_DLL_PATH "${LUYO_AI_RUNTIME_DIR}/${LUYO_AI_REQUIRED}")
  if(NOT EXISTS "${LUYO_AI_DLL_PATH}")
    message(FATAL_ERROR
      "Missing Windows on-device AI runtime: ${LUYO_AI_DLL_PATH}. "
      "Run `python tools/fetch_ai_runtime.py` from the repository root, then rebuild.")
  endif()
  list(APPEND LUYO_AI_RUNTIME_DLLS "${LUYO_AI_DLL_PATH}")
endforeach()
# CPU backend 按 CPU 指令集分发的多个 ggml-cpu-*.dll 变体；至少需要一个。
file(GLOB LUYO_AI_CPU_BACKENDS CONFIGURE_DEPENDS
  "${LUYO_AI_RUNTIME_DIR}/ggml-cpu-*.dll")
if(NOT LUYO_AI_CPU_BACKENDS)
  message(FATAL_ERROR
    "No ggml-cpu-*.dll in ${LUYO_AI_RUNTIME_DIR}. "
    "Run `python tools/fetch_ai_runtime.py` from the repository root, then rebuild.")
endif()
list(APPEND LUYO_AI_RUNTIME_DLLS ${LUYO_AI_CPU_BACKENDS})

# (1) `flutter build windows` 的 install 步骤把 DLL 放进 Release 目录；
# (2) POST_BUILD 同步到构建树里的可执行文件旁，直接运行/调试与 Inno [Files] 都能拿到。
foreach(LUYO_AI_DLL IN LISTS LUYO_AI_RUNTIME_DLLS)
  install(FILES "${LUYO_AI_DLL}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endforeach()
add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${LUYO_AI_RUNTIME_DLLS}
    "$<TARGET_FILE_DIR:${BINARY_NAME}>"
  COMMENT "Copying llama.cpp runtime DLLs next to ${BINARY_NAME}"
  VERBATIM)

# 第三方许可证随包分发（MIT / LLVM OpenMP exception）；脚本解出的许可证原件放这里。
file(GLOB LUYO_AI_RUNTIME_LICENSES CONFIGURE_DEPENDS
  "${LUYO_AI_RUNTIME_DIR}/LICENSE*"
  "${LUYO_AI_RUNTIME_DIR}/license*")
if(LUYO_AI_RUNTIME_LICENSES)
  install(FILES ${LUYO_AI_RUNTIME_LICENSES}
    DESTINATION "${INSTALL_BUNDLE_DATA_DIR}/licenses/ai"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the hook/build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
