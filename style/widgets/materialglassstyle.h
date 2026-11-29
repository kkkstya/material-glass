/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later

    MaterialGlassStyle: a QProxyStyle over Breeze that redraws the controls M3 cares
    about most, and leaves everything else to Breeze.

    Overridden (whole controls, because Breeze draws their parts internally):
      - push buttons: fully rounded; default button = filled (primary),
        others = tonal (a primary tint over the button color), flat = text button
      - check boxes and radio buttons: M3 selection controls
      - line edits: outlined M3 text field (medium corners, 2px primary on focus)
      - sliders: M3 Expressive slider (thick rounded track, bar handle, gaps)
      - progress bars: M3 linear progress indicator (rounded track, gap, stop dot)
      - item views (Dolphin, sidebars, lists): pill-shaped selection and hover,
        like the M3 navigation drawer's active indicator
      - tab bars: pill tabs, the selected tab gets a tonal container; no tab frame
      - scroll bars: thin pill thumb without a track, wider on hover
      - combo boxes: outlined M3 dropdown with medium corners and crisp chevron
      - menus: M3 surface container with pill-shaped hover/active item indicators
      - frames: no hard panel frames; separators become M3 dividers
    Colors come from the widget palette, which the Material Glass color scheme fills
    with M3 roles (Highlight = primary, HighlightedText = on primary,
    Button = surface container highest, Base = surface, Text = on surface).
*/

#pragma once

#include <QProxyStyle>

class MaterialGlassStyle : public QProxyStyle
{
    Q_OBJECT

public:
    MaterialGlassStyle();

    void polish(QWidget *widget) override;
    void unpolish(QWidget *widget) override;
    using QProxyStyle::polish;
    using QProxyStyle::unpolish;

    void drawControl(ControlElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override;
    void drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override;
    void drawComplexControl(ComplexControl control, const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const override;

    int pixelMetric(PixelMetric metric, const QStyleOption *option, const QWidget *widget) const override;
    QSize sizeFromContents(ContentsType type, const QStyleOption *option, const QSize &size, const QWidget *widget) const override;
    QRect subControlRect(ComplexControl control, const QStyleOptionComplex *option, SubControl subControl, const QWidget *widget) const override;

private:
    void drawPushButton(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
    void drawCheckIndicator(const QStyleOption *option, QPainter *painter, bool radio) const;
    void drawSlider(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const;
    void drawProgressBar(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
    void drawItemViewItem(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
    void drawTab(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
    void drawScrollBar(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const;
    void drawComboBox(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const;
    void drawMenuItem(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
    void drawFrame(const QStyleOption *option, QPainter *painter, const QWidget *widget) const;
};
