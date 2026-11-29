/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later

    Material Glass window decoration (KDecoration3).

    Project decision (M3 has no window title bars):
      - the title bar merges with the window's toolbar: same "surface container"
        color (the [WM] colors of the Material Glass color scheme), no separator line;
      - window buttons are round tonal M3 icon buttons on the right;
      - corners use the M3 "medium" radius (12dp) on all four sides. KWin clips the
        whole window to Decoration::borderRadius(), including the bottom corners
        drawn by the application. Maximized, tiled and edge-adjacent windows get 0;
      - the shadow follows M3 elevation: level 3 when active, level 1 when inactive.
*/

#pragma once

#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButtonGroup>
#include <KDecoration3/DecorationShadow>

#include <QColor>
#include <QVariantList>

#include <memory>

namespace MaterialGlass
{

class Decoration : public KDecoration3::Decoration
{
    Q_OBJECT

public:
    explicit Decoration(QObject *parent = nullptr, const QVariantList &args = QVariantList());
    ~Decoration() override;

    bool init() override;
    void paint(QPainter *painter, const QRectF &repaintArea) override;

    // Colors used by the buttons, resolved from the active color scheme.
    QColor titleBarColor() const;
    QColor foregroundColor() const;
    QColor containerColor() const;     // tonal button container
    QColor errorColor() const;         // close button hover container
    QColor onErrorColor() const;

    static constexpr qreal titleBarHeight = 40;
    static constexpr qreal buttonSize = 28;
    static constexpr qreal buttonSpacing = 8;
    static constexpr qreal sideMargin = 8;
    static constexpr qreal cornerRadius = 12; // M3 "medium"

private:
    void updateLayout();
    void updateShape();
    void updateShadow();
    bool isFlush() const; // no rounded corners: maximized, tiled or touching a screen edge

    std::unique_ptr<KDecoration3::DecorationButtonGroup> m_leftButtons;
    std::unique_ptr<KDecoration3::DecorationButtonGroup> m_rightButtons;
};

} // namespace MaterialGlass
