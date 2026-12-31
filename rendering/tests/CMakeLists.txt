add_executable(simrender_tests tests.cpp)
target_link_libraries(simrender_tests PRIVATE simrender)
target_compile_options(simrender_tests PRIVATE -Wall)
set(METAL "${CMAKE_CURRENT_SOURCE_DIR}/../../objc-frameworks/metal")
file(GLOB METAL_HEADERS "${METAL}/include/*.h")
add_custom_command(OUTPUT effects.metallib COMMAND "${METAL}/metalc" "${CMAKE_CURRENT_SOURCE_DIR}/effects.metal" -o "${CMAKE_CURRENT_BINARY_DIR}/effects.metallib"
  DEPENDS effects.metal "${METAL}/metalc" ${METAL_HEADERS})
add_custom_target(simrender_effects DEPENDS effects.metallib)
add_dependencies(simrender_tests simrender_effects)
target_compile_definitions(simrender_tests PRIVATE EFFECTS="${CMAKE_CURRENT_BINARY_DIR}/effects.metallib" FONTS="${CMAKE_CURRENT_SOURCE_DIR}/../fonts")
add_test(NAME unit COMMAND simrender_tests)

# The header must stay usable from plain C.
add_executable(simrender_scenes scenes.c)
target_link_libraries(simrender_scenes PRIVATE simrender m)
target_compile_options(simrender_scenes PRIVATE -Wall -Wextra)
add_test(NAME scenes COMMAND simrender_scenes "${CMAKE_CURRENT_BINARY_DIR}")

# Prints text widths for scripts/fit-font-widths.py.
add_executable(simrender_measure measure.c)
target_link_libraries(simrender_measure PRIVATE simrender)

# Needs test-apps/02-canvas-uikit, so it is not a ctest; see scripts/compare-canvas.py.
add_executable(simrender_canvas canvas.c)
target_link_libraries(simrender_canvas PRIVATE simrender m)
target_compile_options(simrender_canvas PRIVATE -Wall)
add_executable(simrender_material material.c)
target_link_libraries(simrender_material PRIVATE simrender)

# Draws glass over a PNG, for comparison with Apple's screenshots and for timing; see scripts/compare-glass.py.
add_executable(simrender_glass glass.c)
target_link_libraries(simrender_glass PRIVATE simrender m)
target_compile_options(simrender_glass PRIVATE -Wall -Wextra)

# Lays out and draws samples in many scripts; see scripts/compare-text.py.
add_executable(simrender_text text.c)
target_link_libraries(simrender_text PRIVATE simrender)
target_compile_options(simrender_text PRIVATE -Wall -Wextra)
