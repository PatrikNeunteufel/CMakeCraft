# ==============================================================================
# CMakeLists.txt – <MyProject> (consumer of CMakeCraft)
# ==============================================================================
#
# The build system (CMakeCraft) is NOT in this repo: configuring fetches it to
# .externals/ in the pinned version (cmakecraft.pin). What is built is defined
# by Solution.json alone.
#
#   Change the version:          edit cmakecraft.pin
#   Develop the build system:    -DCMAKECRAFT_LOCAL_DIR=../CMakeCraft
#   Documentation:               docs/en/guide/userguides/Neues_Projekt_Guide.md
#
# The top-level CMakeLists.txt of a consumer needs no more than these lines.
# Targets, tests and externals come from Solution.json, and so do the name and
# version of the project. The line project(... LANGUAGES NONE) is mandatory all
# the same (since CMakeCraft v0.13.0, otherwise E005): without it CMake inserts
# a project() of its own BEFORE cmake_minimum_required() and sets up the
# compilers by old rules (e.g. the wrong CRT in the Testing configuration).
#
# ==============================================================================

cmake_minimum_required(VERSION 3.26)
project(MyProject LANGUAGES NONE)   # name/version come from Solution.json

include("${CMAKE_CURRENT_LIST_DIR}/CMakeCraftBootstrap.cmake")
