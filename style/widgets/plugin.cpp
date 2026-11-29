/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later

    Qt style plugin: registers the "MaterialGlass" widget style
    (kdeglobals [KDE] widgetStyle=MaterialGlass).
*/

#include "materialglassstyle.h"

#include <QStylePlugin>

class MaterialGlassStylePlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "materialglass.json")

public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(QLatin1String("MaterialGlass"), Qt::CaseInsensitive) == 0) {
            return new MaterialGlassStyle;
        }
        return nullptr;
    }
};

#include "plugin.moc"
