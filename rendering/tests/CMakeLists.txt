add_executable(simrender_tests tests.cpp)
target_link_libraries(simrender_tests PRIVATE simrender)
target_compile_options(simrender_tests PRIVATE -Wall)
add_test(NAME unit COMMAND simrender_tests)

# The header must stay usable from plain C.
add_executable(simrender_scenes scenes.c)
target_link_libraries(simrender_scenes PRIVATE simrender m)
target_compile_options(simrender_scenes PRIVATE -Wall -Wextra)
add_test(NAME scenes COMMAND simrender_scenes "${CMAKE_CURRENT_BINARY_DIR}")
