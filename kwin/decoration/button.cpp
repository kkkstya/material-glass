/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "button.h"
#include "decoration.h"

#include <KDecoration3/DecoratedWindow>

#include <QEasingCurve>
#include <QPainter>
#include <QPainterPath>

namespace MaterialGlass
{

using KDecoration3::DecorationButtonType;

Button::Button(DecorationButtonType type, Decoration *decoration, QObject *parent)
    : KDecoration3::DecorationButton(type, decoration, parent)
{
    setGeometry(QRectF(0, 0, Decoration::buttonSize, Decoration::buttonSize));

    // M3 Expressive "fast effects": cubic-bezier(0.31, 0.94, 0.34, 1.00), 150ms.
    QEasingCurve curve(QEasingCurve::BezierSpline);
    curve.addCubicBezierSegment(QPointF(0.31, 0.94), QPointF(0.34, 1.0), QPointF(1.0, 1.0));
    m_hoverAnimation.setEasingCurve(curve);
    m_hoverAnimation.setDuration(150);
    connect(&m_hoverAnimation, &QVariantAnimation::valueChanged, this, [this](const QVariant &value) {
        m_hover = value.toReal();
        update();
    });
    connect(this, &KDecoration3::DecorationButton::hoveredChanged, this, [this](bool hovered) {
        m_hoverAnimation.stop();
        m_hoverAnimation.setStartValue(m_hover);
        m_hoverAnimation.setEndValue(hovered ? 1.0 : 0.0);
        m_hoverAnimation.start();
    });
    connect(this, &KDecoration3::DecorationButton::pressedChanged, this, [this] { update(); });

    auto *window = decoration->window();
    if (type == DecorationButtonType::Maximize) {
        setVisible(window->isMaximizeable());
        connect(window, &KDecoration3::DecoratedWindow::maximizeableChanged, this, &Button::setVisible);
    } else if (type == DecorationButtonType::Minimize) {
        setVisible(window->isMinimizeable());
        connect(window, &KDecoration3::DecoratedWindow::minimizeableChanged, this, &Button::setVisible);
    } else if (type == DecorationButtonType::Close) {
        setVisible(window->isCloseable());
        connect(window, &KDecoration3::DecoratedWindow::closeableChanged, this, &Button::setVisible);
    } else if (type == DecorationButtonType::ContextHelp) {
        setVisible(window->providesContextHelp());
        connect(window, &KDecoration3::DecoratedWindow::providesContextHelpChanged, this, &Button::setVisible);
    } else if (type == DecorationButtonType::Shade) {
        setVisible(window->isShadeable());
        connect(window, &KDecoration3::DecoratedWindow::shadeableChanged, this, &Button::setVisible);
    } else if (type == DecorationButtonType::ApplicationMenu) {
        setVisible(window->hasApplicationMenu());
        connect(window, &KDecoration3::DecoratedWindow::hasApplicationMenuChanged, this, &Button::setVisible);
    }
    connect(window, &KDecoration3::DecoratedWindow::activeChanged, this, [this] { update(); });
    connect(window, &KDecoration3::DecoratedWindow::maximizedChanged, this, [this] { update(); });
}

KDecoration3::DecorationButton *Button::create(DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
{
    auto *d = qobject_cast<Decoration *>(decoration);
    if (!d) {
        return nullptr;
    }
    switch (type) {
    case DecorationButtonType::Menu:
    case DecorationButtonType::ApplicationMenu:
    case DecorationButtonType::OnAllDesktops:
    case DecorationButtonType::Minimize:
    case DecorationButtonType::Maximize:
    case DecorationButtonType::Close:
    case DecorationButtonType::ContextHelp:
    case DecorationButtonType::Shade:
    case DecorationButtonType::KeepBelow:
    case DecorationButtonType::KeepAbove:
        return new Button(type, d, parent);
    default:
        return nullptr;
    }
}

void Button::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    if (!isVisible()) {
        return;
    }
    auto *d = static_cast<Decoration *>(decoration());

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    const QRectF box = geometry();
    const bool close = type() == DecorationButtonType::Close;
    const bool active = d->window()->isActive();

    // Container: tonal circle; the close button turns into the error container on hover.
    QColor container = d->containerColor();
    QColor content = d->foregroundColor();
    if (!active) {
        container.setAlphaF(container.alphaF() * 0.6);
        content.setAlphaF(0.6);
    }
    if (close && m_hover > 0) {
        container = QColor::fromRgbF(container.redF() + (d->errorColor().redF() - container.redF()) * m_hover,
                                     container.greenF() + (d->errorColor().greenF() - container.greenF()) * m_hover,
                                     container.blueF() + (d->errorColor().blueF() - container.blueF()) * m_hover);
        if (m_hover > 0.5) {
            content = d->onErrorColor();
        }
    }

    // M3 Expressive: the shape tightens while pressed (full -> medium).
    const qreal radius = isPressed() ? 8.0 : box.height() / 2;
    painter->setPen(Qt::NoPen);
    painter->setBrush(container);
    painter->drawRoundedRect(box, radius, radius);

    // State layer: content color at 8% hover, 12% pressed (not on the close button's error fill).
    if (!close || m_hover == 0) {
        QColor layer = d->foregroundColor();
        layer.setAlphaF(isPressed() ? 0.12 : 0.08 * m_hover);
        painter->setBrush(layer);
        painter->drawRoundedRect(box, radius, radius);
    }

    QPen pen(content, 1.5);
    pen.setCapStyle(Qt::RoundCap);
    pen.setJoinStyle(Qt::RoundJoin);
    painter->setPen(pen);
    painter->setBrush(Qt::NoBrush);
    paintGlyph(painter, box);

    painter->restore();
}

void Button::paintGlyph(QPainter *painter, const QRectF &box) const
{
    // Glyphs follow Material Symbols Rounded proportions on a 10px grid in the center.
    const QPointF c = box.center();
    const qreal s = 5.0;
    auto *window = decoration()->window();

    switch (type()) {
    case DecorationButtonType::Close:
        painter->drawLine(c + QPointF(-s * 0.8, -s * 0.8), c + QPointF(s * 0.8, s * 0.8));
        painter->drawLine(c + QPointF(s * 0.8, -s * 0.8), c + QPointF(-s * 0.8, s * 0.8));
        break;
    case DecorationButtonType::Minimize:
        painter->drawLine(c + QPointF(-s, s * 0.6), c + QPointF(s, s * 0.6));
        break;
    case DecorationButtonType::Maximize:
        if (window->isMaximized()) {
            // "Restore": two overlapping rounded squares.
            painter->drawRoundedRect(QRectF(c.x() - s, c.y() - s * 0.4, s * 1.4, s * 1.4), 1.5, 1.5);
            QPainterPath back;
            back.moveTo(c.x() - s * 0.4, c.y() - s * 0.4);
            back.lineTo(c.x() - s * 0.4, c.y() - s);
            back.lineTo(c.x() + s, c.y() - s);
            back.lineTo(c.x() + s, c.y() + s * 0.4);
            back.lineTo(c.x() + s * 0.4, c.y() + s * 0.4);
            painter->drawPath(back);
        } else {
            painter->drawRoundedRect(QRectF(c.x() - s * 0.9, c.y() - s * 0.9, s * 1.8, s * 1.8), 2, 2);
        }
        break;
    case DecorationButtonType::Menu:
        window->icon().paint(painter, QRectF(c.x() - 8, c.y() - 8, 16, 16).toRect());
        break;
    case DecorationButtonType::ApplicationMenu:
        for (int i = -1; i <= 1; ++i) {
            painter->drawLine(c + QPointF(-s * 0.8, i * s * 0.6), c + QPointF(s * 0.8, i * s * 0.6));
        }
        break;
    case DecorationButtonType::OnAllDesktops:
        painter->drawEllipse(c, s * 0.5, s * 0.5);
        if (isChecked()) {
            painter->setBrush(painter->pen().color());
            painter->drawEllipse(c, s * 0.5, s * 0.5);
        }
        break;
    case DecorationButtonType::ContextHelp:
        painter->drawArc(QRectF(c.x() - s * 0.6, c.y() - s, s * 1.2, s * 1.2), 180 * 16, -270 * 16);
        painter->drawLine(c + QPointF(0, s * 0.2), c + QPointF(0, s * 0.4));
        painter->drawPoint(c + QPointF(0, s * 0.9));
        break;
    case DecorationButtonType::Shade:
        painter->drawLine(c + QPointF(-s, -s * 0.6), c + QPointF(s, -s * 0.6));
        painter->drawPolyline(QPolygonF({c + QPointF(-s * 0.6, s * 0.5), c + QPointF(0, 0), c + QPointF(s * 0.6, s * 0.5)}));
        break;
    case DecorationButtonType::KeepAbove:
        painter->drawPolyline(QPolygonF({c + QPointF(-s * 0.7, s * 0.2), c + QPointF(0, -s * 0.5), c + QPointF(s * 0.7, s * 0.2)}));
        break;
    case DecorationButtonType::KeepBelow:
        painter->drawPolyline(QPolygonF({c + QPointF(-s * 0.7, -s * 0.2), c + QPointF(0, s * 0.5), c + QPointF(s * 0.7, -s * 0.2)}));
        break;
    default:
        break;
    }
}

} // namespace MaterialGlass
