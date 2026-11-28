# Plasma M3 window decoration (KDecoration3 plugin).

add_library(plasmam3decoration MODULE
    decoration.cpp
    button.cpp
)

set_target_properties(plasmam3decoration PROPERTIES
    OUTPUT_NAME plasmam3
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/org.kde.kdecoration3"
)

target_link_libraries(plasmam3decoration PRIVATE
    KDecoration3::KDecoration
    KF6::CoreAddons
    KF6::ColorScheme
    Qt6::Gui
)

install(TARGETS plasmam3decoration DESTINATION ${KDE_INSTALL_PLUGINDIR}/org.kde.kdecoration3)
