/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later

    A round tonal M3 icon button for the Material Glass window decoration.
*/

#pragma once

#include <KDecoration3/DecorationButton>

#include <QVariantAnimation>

namespace MaterialGlass
{

class Decoration;

class Button : public KDecoration3::DecorationButton
{
    Q_OBJECT

public:
    Button(KDecoration3::DecorationButtonType type, Decoration *decoration, QObject *parent = nullptr);

    static KDecoration3::DecorationButton *create(KDecoration3::DecorationButtonType type,
                                                  KDecoration3::Decoration *decoration,
                                                  QObject *parent);

    void paint(QPainter *painter, const QRectF &repaintArea) override;

private:
    void paintGlyph(QPainter *painter, const QRectF &box) const;

    // 0..1 hover progress, animated with the M3 "fast effects" curve.
    qreal m_hover = 0;
    QVariantAnimation m_hoverAnimation;
};

} // namespace MaterialGlass
