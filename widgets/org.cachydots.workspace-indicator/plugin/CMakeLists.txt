cmake_minimum_required(VERSION 3.22)
project(CachyWorkspaceQmlPlugin LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 6.8 REQUIRED COMPONENTS Core Qml)
find_path(TASKMANAGER_INCLUDE_DIR taskmanager/virtualdesktopinfo.h REQUIRED)
find_library(TASKMANAGER_LIBRARY taskmanager REQUIRED)

add_library(cachydotsworkspaceplugin MODULE
    WorkspaceInfo.cpp
    WorkspaceInfo.h
    WorkspacePlugin.cpp
)
target_include_directories(cachydotsworkspaceplugin PRIVATE ${TASKMANAGER_INCLUDE_DIR})
target_link_libraries(cachydotsworkspaceplugin PRIVATE Qt6::Core Qt6::Qml ${TASKMANAGER_LIBRARY})
set_target_properties(cachydotsworkspaceplugin PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/org/cachydots/workspace"
)

install(TARGETS cachydotsworkspaceplugin LIBRARY DESTINATION lib/qml/org/cachydots/workspace)
install(FILES qmldir DESTINATION lib/qml/org/cachydots/workspace)
