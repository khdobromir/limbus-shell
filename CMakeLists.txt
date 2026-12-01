cmake_minimum_required(VERSION 4.2)
project(Limbus VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 6.8 REQUIRED COMPONENTS Qml Quick)
qt_standard_project_setup(REQUIRES 6.8)

set(qml_import_root "${CMAKE_CURRENT_BINARY_DIR}/qml")
set_source_files_properties(src/FrameView.qml PROPERTIES QT_RESOURCE_ALIAS FrameView.qml)
set_source_files_properties(src/FrameSection.qml PROPERTIES QT_RESOURCE_ALIAS FrameSection.qml)
qt_add_library(limbuscore MODULE)
qt_add_qml_module(limbuscore
    URI Limbus.Core
    PLUGIN_TARGET limbuscore
    OUTPUT_DIRECTORY "${qml_import_root}/Limbus/Core"
    SOURCES src/framegeometry.hpp src/framegeometry.cpp
    QML_FILES src/FrameView.qml src/FrameSection.qml
)
target_include_directories(limbuscore PRIVATE src)
target_link_libraries(limbuscore PRIVATE Qt6::Quick)

include(CTest)
if(BUILD_TESTING)
    find_program(QUICKSHELL_EXECUTABLE NAMES quickshell qs REQUIRED)
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    qt_add_executable(geometry_test tests/geometry_test.cpp)
    set_target_properties(geometry_test PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN TRUE)
    target_link_libraries(geometry_test PRIVATE Qt6::Qml)
    add_dependencies(geometry_test limbuscore)
    add_test(NAME geometry-and-native-import COMMAND geometry_test "${qml_import_root}")
    add_test(NAME omarchy-theme-reload COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/tests/theme_reload.sh"
        "${QUICKSHELL_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}")
    set_tests_properties(omarchy-theme-reload PROPERTIES TIMEOUT 20)
    add_test(NAME omarchy-replacement-supervisor COMMAND Python3::Interpreter -B
        "${CMAKE_CURRENT_SOURCE_DIR}/tests/replacement_test.py")
    set_tests_properties(omarchy-replacement-supervisor PROPERTIES TIMEOUT 10)

    add_test(NAME qml-lint COMMAND Qt6::qmllint -I "${qml_import_root}" --max-warnings 0
        "${CMAKE_CURRENT_SOURCE_DIR}/src/FrameView.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/FrameSection.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/shell.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/FrameOutput.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/Reservation.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/VisualStyle.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/WorkspaceDrawer.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/WorkspaceStrip.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/adapters/HyprlandState.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/adapters/Standalone.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/adapters/OmarchyPalette.qml"
    )
endif()
