# Material Glass: native components (C++).
#
#   kwin/glass        Liquid Glass KWin effect        (needs kwin-dev)
#   kwin/decoration   window decoration (KDecoration3)
#   style/widgets     MaterialGlass widget style (QProxyStyle over Breeze)
#
# Build and install per-user:
#   cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=$HOME/.local
#   cmake --build build && cmake --install build
# The Qt and KWin plugin paths under ~/.local must then be on QT_PLUGIN_PATH
# (install.sh --native writes that into ~/.config/plasma-workspace/env/).

cmake_minimum_required(VERSION 3.22)
project(material-glass VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(ECM 6.0 REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(FeatureSummary)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

option(BUILD_KWIN_EFFECT "Build the Liquid Glass KWin effect (needs kwin-dev of the running Plasma)" ON)
option(BUILD_DECORATION "Build the window decoration" ON)
option(BUILD_WIDGET_STYLE "Build the widget style" ON)

find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui Widgets)
find_package(KF6 REQUIRED COMPONENTS CoreAddons Config ColorScheme)

if (BUILD_DECORATION OR BUILD_KWIN_EFFECT)
    find_package(KDecoration3 REQUIRED)
endif()

if (BUILD_KWIN_EFFECT)
    find_package(KWin REQUIRED)
    add_subdirectory(kwin/glass)
endif()

if (BUILD_DECORATION)
    add_subdirectory(kwin/decoration)
endif()

if (BUILD_WIDGET_STYLE)
    add_subdirectory(style/widgets)
endif()

feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)
