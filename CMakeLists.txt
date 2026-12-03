cmake_minimum_required(VERSION 4.2)
project(Limbus VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 6.8 REQUIRED COMPONENTS Qml Quick Network DBus Concurrent)
find_package(PkgConfig REQUIRED)
pkg_check_modules(GIO REQUIRED IMPORTED_TARGET gio-unix-2.0)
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
        src/configuration.hpp src/configuration.cpp
        src/weather.hpp src/weather.cpp src/sessiontools.hpp src/sessiontools.cpp
        src/launchercatalog.hpp src/launchercatalog.cpp
    QML_FILES src/FrameView.qml src/FrameSection.qml
)
target_include_directories(limbuscore PRIVATE src)
target_link_libraries(limbuscore PRIVATE Qt6::Quick Qt6::Network Qt6::DBus Qt6::Concurrent PkgConfig::GIO)

include(CTest)
if(BUILD_TESTING)
    find_program(QUICKSHELL_EXECUTABLE NAMES quickshell qs REQUIRED)
    find_program(DBUS_RUN_SESSION_EXECUTABLE dbus-run-session REQUIRED)
    find_program(GDBUS_EXECUTABLE gdbus REQUIRED)
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    qt_add_executable(geometry_test tests/geometry_test.cpp)
    set_target_properties(geometry_test PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN TRUE)
    target_link_libraries(geometry_test PRIVATE Qt6::Qml)
    add_dependencies(geometry_test limbuscore)
    add_test(NAME geometry-and-native-import COMMAND geometry_test "${qml_import_root}")
    qt_add_executable(configuration_test tests/configuration_test.cpp src/configuration.cpp)
    set_target_properties(configuration_test PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN TRUE)
    target_include_directories(configuration_test PRIVATE src)
    target_link_libraries(configuration_test PRIVATE Qt6::Qml Qt6::Concurrent)
    add_test(NAME configuration-transaction COMMAND configuration_test)
    set_tests_properties(configuration-transaction PROPERTIES TIMEOUT 20)
    qt_add_executable(weather_test tests/weather_test.cpp src/weather.cpp)
    set_target_properties(weather_test PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN TRUE)
    target_include_directories(weather_test PRIVATE src)
    target_link_libraries(weather_test PRIVATE Qt6::Qml Qt6::Network)
    add_test(NAME weather-forecast-validation COMMAND weather_test)
    qt_add_executable(launcher_test tests/launcher_test.cpp src/launchercatalog.cpp)
    set_target_properties(launcher_test PROPERTIES QT_QML_MODULE_NO_IMPORT_SCAN TRUE)
    target_include_directories(launcher_test PRIVATE src)
    target_link_libraries(launcher_test PRIVATE Qt6::Qml Qt6::Concurrent PkgConfig::GIO)
    add_test(NAME launcher-query COMMAND launcher_test "${CMAKE_CURRENT_SOURCE_DIR}/tests")
    add_test(NAME omarchy-theme-reload COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/tests/theme_reload.sh"
        "${QUICKSHELL_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}" "${qml_import_root}")
    set_tests_properties(omarchy-theme-reload PROPERTIES TIMEOUT 20)
    add_test(NAME omarchy-replacement-supervisor COMMAND Python3::Interpreter -B
        "${CMAKE_CURRENT_SOURCE_DIR}/tests/replacement_test.py")
    set_tests_properties(omarchy-replacement-supervisor PROPERTIES TIMEOUT 10)
    add_test(NAME notification-lifecycle COMMAND Python3::Interpreter -B
        "${CMAKE_CURRENT_SOURCE_DIR}/tests/notification_test.py" "${QUICKSHELL_EXECUTABLE}"
        "${GDBUS_EXECUTABLE}" "${DBUS_RUN_SESSION_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}" "${qml_import_root}")
    set_tests_properties(notification-lifecycle PROPERTIES TIMEOUT 25)

    add_test(NAME qml-lint COMMAND Qt6::qmllint -I "${qml_import_root}" --max-warnings 0
        "${CMAKE_CURRENT_SOURCE_DIR}/src/FrameView.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/FrameSection.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/shell.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/FrameOutput.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/Reservation.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/VisualStyle.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/WorkspaceDrawer.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/WorkspaceStrip.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/AudioControls.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/Backlight.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/CalendarPane.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/Dashboard.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/DashboardStrip.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/BarWidget.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/SettingsPane.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/SettingsField.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/SettingsWidgets.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/DrawerText.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/FrameButton.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/FrameGlyph.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/Launcher.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/LevelOsd.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/MediaCenter.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/MediaState.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/NetworkControls.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/NotificationCard.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/NotificationCenter.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/NotificationEntry.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/NotificationState.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/PowerControls.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/SystemState.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/TrayIcon.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/VolumeControl.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/WeatherPane.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/adapters/HyprlandState.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/qml/adapters/OmarchyPalette.qml"
        "${CMAKE_CURRENT_SOURCE_DIR}/tests/notification_fixture.qml"
    )
endif()
