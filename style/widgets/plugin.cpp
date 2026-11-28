/*
    SPDX-FileCopyrightText: 2026 Plasma M3 contributors
    SPDX-License-Identifier: GPL-3.0-or-later

    Qt style plugin: registers the "PlasmaM3" widget style
    (kdeglobals [KDE] widgetStyle=PlasmaM3).
*/

#include "plasmam3style.h"

#include <QStylePlugin>

class PlasmaM3StylePlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "plasmam3.json")

public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(QLatin1String("PlasmaM3"), Qt::CaseInsensitive) == 0) {
            return new PlasmaM3Style;
        }
        return nullptr;
    }
};

#include "plugin.moc"
