cmake_minimum_required(VERSION 3.24)
project(simrender CXX C)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_C_STANDARD 11)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

# Made by scripts/build-skia.sh.
set(SKIA_DIR "${CMAKE_CURRENT_SOURCE_DIR}/build/skia" CACHE PATH "Skia checkout")
set(SKIA_LIBS "${SKIA_DIR}/out/simrender" CACHE PATH "Skia build output")

# build-skia.sh changes a line of Skia. An older checkout still has it.
file(STRINGS "${SKIA_DIR}/modules/skparagraph/src/TextLine.cpp" unpatched REGEX "fShift \\+= cluster->getHalfLetterSpacing")
if(unpatched)
  message(FATAL_ERROR "Skia in ${SKIA_DIR} is out of date. Run scripts/build-skia.sh again.")
endif()

find_package(PkgConfig REQUIRED)
pkg_check_modules(DEPS REQUIRED IMPORTED_TARGET harfbuzz freetype2 icu-uc icu-i18n libpng libjpeg libwebp libwebpmux libwebpdemux zlib expat)

add_library(simrender SHARED src/path.cpp src/context.cpp src/font.cpp src/text.cpp src/animation.cpp src/layer.cpp src/material.cpp src/glass.cpp)
target_include_directories(simrender PUBLIC include PRIVATE "${SKIA_DIR}")
target_compile_options(simrender PRIVATE -Wall -Wextra -Wno-unused-parameter -fvisibility=hidden -fvisibility-inlines-hidden)
# These must match how build-skia.sh configures Skia.
target_compile_definitions(simrender PRIVATE NDEBUG SK_CODEC_DECODES_PNG SK_CODEC_DECODES_JPEG SK_CODEC_DECODES_WEBP
  SK_UNICODE_AVAILABLE SK_UNICODE_ICU_IMPLEMENTATION SK_R32_SHIFT=16)
target_link_libraries(simrender PRIVATE
  "${SKIA_LIBS}/libskparagraph.a" "${SKIA_LIBS}/libskshaper.a" "${SKIA_LIBS}/libskunicode_icu.a"
  "${SKIA_LIBS}/libskunicode_core.a" "${SKIA_LIBS}/libsrpathops.a" "${SKIA_LIBS}/libskia.a" "${SKIA_LIBS}/libskcms.a"
  PkgConfig::DEPS pthread dl)
target_link_options(simrender PRIVATE -Wl,--exclude-libs,ALL -Wl,--no-undefined -Wl,--gc-sections)

enable_testing()
add_subdirectory(tests)
