#Modular cern CMake, D.S. Leonard 2026 MIT
#See DSLeonard-cmake subtree repo on DSLeonard's gitlab.
cmake_minimum_required(VERSION 3.15)


set(base_path ${CMAKE_CURRENT_SOURCE_DIR})

#-----------------------------------------------------------------------------#
# CPM package management provided by DSLGetRepo wrapper
# www.github.dom/DSLeonard-coding/DSLGetRepos
#-----------------------------------------------------------------------------#
include(cmake/DSLGetRepos/DSLGetRepo.cmake)


#-----------------------------------------------------------------------------#
#Configure cmake helpers
#-----------------------------------------------------------------------------#
# Get the helpers.
csp_get_project( DSLeonard-cmake https://github.com/DSLeonard-coding/DSLeonard-cmake master)
set(DSL_CMAKE_PATH "${DSLeonard-cmake_SOURCE_DIR}/cmake/DSL/")

set(SETUP_FILE "DLG4ModuSim_setup.sh")
set(SETUP_SCRIPT "$ENV{HOME}/${SETUP_FILE}")

#-----------------------------------------------------------------------------#
#Include helpers and ROOT/Geant builders
#-----------------------------------------------------------------------------#
include("${DSL_CMAKE_PATH}/cern/Geant4_Target.cmake")
include("${DSL_CMAKE_PATH}/cern/ROOT_Target.cmake")
include("${DSL_CMAKE_PATH}/utils/misc.cmake")
include("${DSL_CMAKE_PATH}/utils/Setup_Paths.cmake")


#-----------------------------------------------------------------------------#
# Set a default build type if none is specified (e.g., when building from command line)
# This is important for consistent behavior.
#-----------------------------------------------------------------------------#
if (NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    message(STATUS "No build type specified, defaulting to Release.")
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Choose the type of build." FORCE)
    # Set the property for the cache entry
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS "Debug" "Release" "RelWithDebInfo" "Debug-ASan")
endif ()
message(STATUS "CMAKE_BUILD_TYPE is: ${CMAKE_BUILD_TYPE}")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(OPTIONS -DG4VIS_USE)

#-----------------------------------------------------------------------------#
#VOLUMEBUILDERS
#-----------------------------------------------------------------------------#
set(VOLUMEBUILDERS_NO_DEMO ON CACHE BOOL "Disable demo executable build" FORCE)
csp_add_project("VolumeBuilders" https://github.com/DSLeonard-coding/VolumeBuilders master)

#-----------------------------------------------------------------------------#
#Include the GeoModules source library config
#-----------------------------------------------------------------------------#
csp_get_project(DLG4GeoModules https://github.com/DSLeonard-coding/DLG4GeoModules master)
include("${DLG4GeoModules_SOURCE_DIR}/GeoModulesConfig.cmake")

#-----------------------------------------------------------------------------#
#DLG4Sim (main)
#-----------------------------------------------------------------------------#
#csp_get_project( DLG4Sim https://github.com/DSLeonard-coding/DLG4Sim master DIR)
csp_add_project( DLG4Sim file:///home/osboxes/repos/DLG4Sim master)

#-----------------------------------------------------------------------------#
#DLG4CoreSim (Geant simulation setup)
#-----------------------------------------------------------------------------#
#csp_get_project( DLG4CoreSim https://github.com/DSLeonard-coding/DLG4CoreSim master DIR)
csp_add_project( DLG4CoreSim file:///home/osboxes/repos/DLG4CoreSim_CUP master )

#-----------------------------------------------------------------------------#
# Optional private / local extensions (gitignored)
#-----------------------------------------------------------------------------#
set(PROJECT_EXTRAS_FILE "${CMAKE_CURRENT_SOURCE_DIR}/project_extras.cmake")
if(EXISTS "${PROJECT_EXTRAS_FILE}")
    message(STATUS "Loading local project extensions from ${PROJECT_EXTRAS_FILE}")
    include("${PROJECT_EXTRAS_FILE}")
endif()

#-----------------------------------------------------------------------------#
# The App
#-----------------------------------------------------------------------------#

# --- Source files ---
file(GLOB_RECURSE SRC_FILES FOLLOW_SYMLINKS CONFIGURE_DEPENDS
        ${base_path}/src/*.cc
)

message(STATUS "Found source files: ${SRC_FILES}")

#---- End Source files----------
set(MAIN_TARGET ModuSim)
add_executable(ModuSim ${SRC_FILES} ${GEOMODULES_SOURCES} )

set_target_properties(${MAIN_TARGET} PROPERTIES
        OUTPUT_NAME "${DLG4_APPNAME}"
)

install(TARGETS ${MAIN_TARGET}
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

add_custom_target(${MAIN_TARGET}_clion_install_target
        DEPENDS ${MAIN_TARGET}  # Add all targets that must be built before install
        COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --target install --config $<CONFIG>
        COMMENT "Run install target"
)

# --- Include directories (as in Makefile) ---
target_include_directories(${MAIN_TARGET} PRIVATE
        ${base_path}
        ${base_path}/include
        ${GEOMODULES_INCLUDE_DIR}
)

# --- Compile options common to all builds ---
target_compile_options(${MAIN_TARGET} PRIVATE
        -mfpmath=sse
        ${OPTIONS}
        -DG4USE_STD11
        -DG4VIS_USE
        -fno-trapping-math
        -ftree-vectorize
        -g
        -fno-math-errno
)

# --- Get git describe ---
execute_process(
        COMMAND git describe --dirty --always
        WORKING_DIRECTORY ${base_path}
        OUTPUT_VARIABLE GIT_DESCRIBE
        OUTPUT_STRIP_TRAILING_WHITESPACE
)
target_compile_definitions(${MAIN_TARGET} PRIVATE GIT_DESCRIBE="${GIT_DESCRIBE}")

# --- Link libraries ---
target_link_libraries(${MAIN_TARGET} PRIVATE
        DLG4Sim
        DLG4CoreSim
        DLG4::VolumeBuilders
)

