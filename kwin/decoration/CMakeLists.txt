# Material Glass window decoration (KDecoration3 plugin).

add_library(materialglassdecoration MODULE
    decoration.cpp
    button.cpp
)

set_target_properties(materialglassdecoration PROPERTIES
    OUTPUT_NAME materialglass
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/org.kde.kdecoration3"
)

target_link_libraries(materialglassdecoration PRIVATE
    KDecoration3::KDecoration
    KF6::CoreAddons
    KF6::ColorScheme
    Qt6::Gui
)

install(TARGETS materialglassdecoration DESTINATION ${KDE_INSTALL_PLUGINDIR}/org.kde.kdecoration3)
