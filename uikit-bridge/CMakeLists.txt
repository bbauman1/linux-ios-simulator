# The Objective-C half: uikit/ under the name UIKitCore (the Swift module takes the name UIKit) and the C layer.
cmake_minimum_required(VERSION 3.22)
project(uikit_bridge LANGUAGES C CXX OBJC)
set(GENERATED "" CACHE PATH "Folder with Exports.m, written by scripts/generate.py")
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/../uikit ${CMAKE_BINARY_DIR}/uikit EXCLUDE_FROM_ALL)
set_target_properties(UIKit PROPERTIES OUTPUT_NAME UIKitCore LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)

file(GLOB EXPORTS CONFIGURE_DEPENDS ${GENERATED}/*.m)
add_library(SimObjC SHARED Sources/SimObjC/SimObjC.m Sources/SimObjC/Flow.m ${EXPORTS})
target_include_directories(SimObjC PRIVATE ../uikit/src ${SIMRENDER_INCLUDE} Sources/SimObjC/include)
target_link_libraries(SimObjC PRIVATE UIKit)
set_source_files_properties(Sources/SimObjC/SimObjC.m PROPERTIES COMPILE_OPTIONS "-fno-objc-arc;-Wno-deprecated-declarations")
set_target_properties(SimObjC PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
target_link_options(SimObjC PRIVATE "-Wl,-rpath,$ORIGIN")
