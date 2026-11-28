# Plasma M3 widget style: a QProxyStyle over Breeze (Qt style plugin).

add_library(plasmam3style MODULE
    plasmam3style.cpp
    plugin.cpp
)

set_target_properties(plasmam3style PROPERTIES
    OUTPUT_NAME plasmam3
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/styles"
)

target_link_libraries(plasmam3style PRIVATE
    Qt6::Widgets
)

install(TARGETS plasmam3style DESTINATION ${KDE_INSTALL_QTPLUGINDIR}/styles)
