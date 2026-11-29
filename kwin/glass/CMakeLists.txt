# Material Glass Liquid Glass: a KWin effect plugin (fork of KWin's blur effect).
# Built against the KWin headers of the exact Plasma version it runs on:
# KWin has no stable plugin ABI, so rebuild after every Plasma update.

set(glass_SOURCES
    glass.cpp
    glass.qrc
    main.cpp
)

list(APPEND CMAKE_AUTOMOC_MACRO_NAMES "KWIN_EFFECT_FACTORY_SUPPORTED_ENABLED")

kconfig_add_kcfg_files(glass_SOURCES glassconfig.kcfgc)

kcoreaddons_add_plugin(materialglass_glass
    SOURCES ${glass_SOURCES}
    INSTALL_NAMESPACE "kwin/effects/plugins"
)

target_link_libraries(materialglass_glass PRIVATE
    KWin::kwin
    KF6::ConfigGui
    KDecoration3::KDecoration
)
