# Material Glass widget style: a QProxyStyle over Breeze (Qt style plugin).

add_library(materialglassstyle MODULE
    materialglassstyle.cpp
    plugin.cpp
)

set_target_properties(materialglassstyle PROPERTIES
    OUTPUT_NAME materialglass
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/styles"
)

target_link_libraries(materialglassstyle PRIVATE
    Qt6::Widgets
)

install(TARGETS materialglassstyle DESTINATION ${KDE_INSTALL_QTPLUGINDIR}/styles)
