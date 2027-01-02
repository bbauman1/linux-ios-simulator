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

# build-skia.sh changes two lines of Skia. An older checkout still has them.
file(STRINGS "${SKIA_DIR}/modules/skparagraph/src/TextLine.cpp" unpatched REGEX "fShift \\+= cluster->getHalfLetterSpacing")
file(STRINGS "${SKIA_DIR}/BUILD.gn" blue_first REGEX "SK_R32_SHIFT=16")
if(unpatched OR blue_first)
  message(FATAL_ERROR "Skia in ${SKIA_DIR} is out of date. Run scripts/build-skia.sh again.")
endif()

find_package(PkgConfig REQUIRED)
pkg_check_modules(DEPS REQUIRED IMPORTED_TARGET harfbuzz freetype2 icu-uc icu-i18n libpng libjpeg libwebp libwebpmux libwebpdemux zlib expat)

add_library(simrender SHARED src/path.cpp src/context.cpp src/image_file.cpp src/more_images.cpp src/apple_png.cpp src/heif.cpp src/font.cpp src/text.cpp src/unicode.cpp src/hyphen.cpp src/wheel.cpp src/animation.cpp src/layer.cpp src/material.cpp src/glass.cpp src/shader.cpp src/blur.cpp src/frame.cpp src/committed.cpp src/kept.cpp src/buffers.cpp src/clip.cpp src/trace.cpp)
# Ubuntu has Chinese, Japanese and Korean letters in two weights only. This font (SIL Open Font License 1.1) has the rest.
# Without it, text looks the same but those two weights stand in for the others.
set(CJK_FONT "${CMAKE_CURRENT_BINARY_DIR}/fonts/NotoSansCJK-VF.otf.ttc")
set(CJK_SHA256 d3d8256cdec8dbcb3552284bc6b20c734dd60c2ee9df83b5758e34807c4bac32)
set(have "")
if(EXISTS "${CJK_FONT}")
  file(SHA256 "${CJK_FONT}" have)
endif()
if(NOT have STREQUAL CJK_SHA256)
  message(STATUS "Downloading Noto Sans CJK (33 MB)")
  file(DOWNLOAD https://raw.githubusercontent.com/notofonts/noto-cjk/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/Variable/OTC/NotoSansCJK-VF.otf.ttc
    "${CJK_FONT}.part" STATUS status TIMEOUT 300)
  if(EXISTS "${CJK_FONT}.part")
    file(SHA256 "${CJK_FONT}.part" have)
  endif()
  if(have STREQUAL CJK_SHA256)
    file(RENAME "${CJK_FONT}.part" "${CJK_FONT}")
  else()
    file(REMOVE "${CJK_FONT}.part")
    message(WARNING "Could not download Noto Sans CJK (${status}). Chinese, Japanese and Korean text will have two weights.")
  endif()
endif()
# The rounded system font: Inter with rounded stroke ends (see scripts/make-rounded-fonts.py).
file(COPY "${CMAKE_CURRENT_SOURCE_DIR}/fonts/" DESTINATION "${CMAKE_CURRENT_BINARY_DIR}/fonts" FILES_MATCHING PATTERN "*.ttf" PATTERN "*.txt")
target_compile_definitions(simrender PRIVATE SR_FONTS="${CMAKE_CURRENT_BINARY_DIR}/fonts")
target_include_directories(simrender PUBLIC include PRIVATE "${SKIA_DIR}")
# Square roots that may set errno keep loops from using vector instructions.
target_compile_options(simrender PRIVATE -Wall -Wextra -Wno-unused-parameter -fno-math-errno -fvisibility=hidden -fvisibility-inlines-hidden)
# These must match how build-skia.sh configures Skia.
target_compile_definitions(simrender PRIVATE NDEBUG SK_CODEC_DECODES_PNG SK_CODEC_DECODES_JPEG SK_CODEC_DECODES_WEBP
  SK_UNICODE_AVAILABLE SK_UNICODE_ICU_IMPLEMENTATION SK_R32_SHIFT=0)
target_link_libraries(simrender PRIVATE
  "${SKIA_LIBS}/libskparagraph.a" "${SKIA_LIBS}/libskshaper.a" "${SKIA_LIBS}/libskunicode_icu.a"
  "${SKIA_LIBS}/libskunicode_core.a" "${SKIA_LIBS}/libsrpathops.a" "${SKIA_LIBS}/libskia.a" "${SKIA_LIBS}/libskcms.a"
  PkgConfig::DEPS pthread dl)
target_link_options(simrender PRIVATE -Wl,--exclude-libs,ALL -Wl,--no-undefined -Wl,--gc-sections
  -Wl,--wrap=_ZN6SkScan11AAAFillPathERK9SkPathRawP9SkBlitterRK7SkIRectS7_b -Wl,--wrap=_ZN14SkAnalyticEdge7setLineERK7SkPointS2_  # see frame.cpp
  -Wl,--wrap=_ZNK8SkAAClip6isRectEv
  -Wl,--wrap=_ZN12SkRasterClip2opERK6SkRectRK8SkMatrix8SkClipOpb -Wl,--wrap=_ZN12SkRasterClip2opERK7SkRRectRK8SkMatrix8SkClipOpb
  -Wl,--wrap=_ZN12SkRasterClip2opERK6SkPathRK8SkMatrix8SkClipOpb  # see clip.cpp
  -Wl,--wrap=_ZN9SkBlitRow9Factory32Ej -Wl,--wrap=_ZN9SkBlitter12ChooseSpriteERK8SkPixmapRK7SkPaintS2_iiP12SkArenaAlloc5sk_spI8SkShaderE  # see blend_rows.cpp
  -Wl,--wrap=_Z15sk_malloc_flagsmj -Wl,--wrap=_Z7sk_freePv -Wl,--wrap=_Z16sk_realloc_throwPvm)  # see buffers.cpp

target_sources(simrender PRIVATE src/blend_rows.cpp src/gradient_rows.cpp src/draw_rows.cpp src/tilted_rows.cpp src/solids.cpp src/mesh.cpp src/pdf.cpp)
# Skia's PDF writer. The Skia build leaves it out, and pdf.cpp has the part that reads fonts.
file(GLOB SKIA_PDF "${SKIA_DIR}/src/pdf/*.cpp")
list(FILTER SKIA_PDF EXCLUDE REGEX "SkDocument_PDF_None|SkPDFSubsetFont")
list(APPEND SKIA_PDF "${SKIA_DIR}/src/utils/SkClipStackUtils.cpp")
target_sources(simrender PRIVATE ${SKIA_PDF})
set_source_files_properties(${SKIA_PDF} PROPERTIES COMPILE_OPTIONS "-w;-O1")

enable_testing()
add_subdirectory(tests)
