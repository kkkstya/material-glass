/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "materialglassstyle.h"

#include <QAbstractButton>
#include <QCheckBox>
#include <QComboBox>
#include <QFrame>
#include <QLineEdit>
#include <QMenu>
#include <QPainter>
#include <QPainterPath>
#include <QProgressBar>
#include <QPushButton>
#include <QRadioButton>
#include <QSlider>
#include <QStyleFactory>
#include <QStyleOption>

namespace
{

// M3 shape scale (dp == logical px).
constexpr qreal cornerExtraSmall = 2;  // checkbox corners (M3 checkbox uses 2dp)
constexpr qreal cornerSmall = 8;       // menu item highlight corners
constexpr qreal cornerMedium = 12;

// M3 state layer opacities.
constexpr qreal hoverLayer = 0.08;
constexpr qreal pressLayer = 0.10;
constexpr qreal disabledContent = 0.38;
constexpr qreal disabledContainer = 0.12;

QColor mix(const QColor &a, const QColor &b, qreal t)
{
    return QColor::fromRgbF(a.redF() + (b.redF() - a.redF()) * t,
                            a.greenF() + (b.greenF() - a.greenF()) * t,
                            a.blueF() + (b.blueF() - a.blueF()) * t,
                            a.alphaF() + (b.alphaF() - a.alphaF()) * t);
}

QColor withAlpha(QColor c, qreal alpha)
{
    c.setAlphaF(c.alphaF() * alpha);
    return c;
}

// M3 roles derived from the palette (the palette already carries M3 colors).
struct Roles {
    QColor primary, onPrimary, tonal, onTonal, surface, onSurface, onSurfaceVariant, outline, track;
    explicit Roles(const QPalette &p)
    {
        primary = p.color(QPalette::Highlight);
        onPrimary = p.color(QPalette::HighlightedText);
        surface = p.color(QPalette::Window);
        onSurface = p.color(QPalette::WindowText);
        onSurfaceVariant = mix(onSurface, surface, 0.25);
        outline = mix(onSurface, surface, 0.5);
        // Tonal container: approximates M3 "secondary container" as a primary tint.
        tonal = mix(p.color(QPalette::Button), primary, 0.18);
        onTonal = p.color(QPalette::ButtonText);
        track = mix(p.color(QPalette::Button), primary, 0.22);
    }
};

void stateLayer(QPainter *painter, const QStyleOption *option, const QPainterPath &shape, const QColor &content)
{
    const bool enabled = option->state & QStyle::State_Enabled;
    if (!enabled) {
        return;
    }
    qreal alpha = 0;
    if (option->state & QStyle::State_Sunken) {
        alpha = pressLayer;
    } else if (option->state & (QStyle::State_MouseOver | QStyle::State_HasFocus)) {
        alpha = hoverLayer;
    }
    if (alpha > 0) {
        painter->fillPath(shape, withAlpha(content, alpha));
    }
}

QPainterPath roundedRect(const QRectF &rect, qreal radius)
{
    QPainterPath path;
    path.addRoundedRect(rect, radius, radius);
    return path;
}

// M3 check mark inside `box` (Jetpack Compose: 0.2,0.5 -> 0.4,0.7 -> 0.8,0.3),
// raised by 1/60 of the box so the ink sits in the middle. Same mark as the
// QQC2 style's m3/Check.qml.
QPainterPath checkMark(const QRectF &box)
{
    const auto at = [&box](qreal x, qreal y) {
        return QPointF(box.left() + box.width() * x, box.top() + box.height() * (y - 1.0 / 60));
    };
    QPainterPath path(at(0.2, 0.5));
    path.lineTo(at(0.4, 0.7));
    path.lineTo(at(0.8, 0.3));
    return path;
}

} // namespace

MaterialGlassStyle::MaterialGlassStyle()
    : QProxyStyle(QStyleFactory::create(QStringLiteral("Breeze")))
{
    setObjectName(QStringLiteral("MaterialGlass"));
}

void MaterialGlassStyle::polish(QWidget *widget)
{
    QProxyStyle::polish(widget);
    if (qobject_cast<QAbstractButton *>(widget) || qobject_cast<QSlider *>(widget) || qobject_cast<QLineEdit *>(widget)
        || widget->inherits("QScrollBar") || widget->inherits("QTabBar")) {
        widget->setAttribute(Qt::WA_Hover, true);
    }
}

void MaterialGlassStyle::unpolish(QWidget *widget)
{
    QProxyStyle::unpolish(widget);
}

// ---- push buttons -------------------------------------------------------------

void MaterialGlassStyle::drawPushButton(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    const auto *button = qstyleoption_cast<const QStyleOptionButton *>(option);
    if (!button) {
        return;
    }
    const Roles r(option->palette);
    const bool enabled = option->state & State_Enabled;
    const bool flat = button->features & QStyleOptionButton::Flat;
    const bool filled = (button->features & QStyleOptionButton::DefaultButton) || (option->state & State_On);

    QColor container = flat ? QColor(Qt::transparent) : filled ? r.primary : r.tonal;
    QColor content = flat ? r.primary : filled ? r.onPrimary : r.onTonal;
    if (!enabled) {
        container = flat ? QColor(Qt::transparent) : withAlpha(r.onSurface, disabledContainer);
        content = withAlpha(r.onSurface, disabledContent);
    }

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    const QRectF rect = QRectF(option->rect).adjusted(1, 1, -1, -1);
    // Fully rounded; tightens to "medium" while pressed (M3 Expressive press morph).
    const qreal radius = (option->state & State_Sunken) ? std::min(cornerMedium, rect.height() / 2) : rect.height() / 2;
    const QPainterPath shape = roundedRect(rect, radius);
    painter->fillPath(shape, container);
    stateLayer(painter, option, shape, content);
    if ((option->state & State_HasFocus) && (option->state & State_KeyboardFocusChange)) {
        painter->setPen(QPen(r.primary, 2));
        painter->drawPath(roundedRect(rect.adjusted(-1, -1, 1, 1), radius + 1));
    }
    painter->restore();

    // Label with the M3 content color.
    QStyleOptionButton label = *button;
    label.palette.setColor(QPalette::ButtonText, content);
    label.rect = subElementRect(SE_PushButtonContents, button, widget);
    QProxyStyle::drawControl(CE_PushButtonLabel, &label, painter, widget);
}

// ---- selection controls ---------------------------------------------------------

void MaterialGlassStyle::drawCheckIndicator(const QStyleOption *option, QPainter *painter, bool radio) const
{
    const Roles r(option->palette);
    const bool enabled = option->state & State_Enabled;
    const bool on = option->state & State_On;
    const bool partial = option->state & State_NoChange;
    const QColor accent = enabled ? r.primary : withAlpha(r.onSurface, disabledContent);
    const QColor idle = enabled ? r.onSurfaceVariant : withAlpha(r.onSurface, disabledContent);

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    // 40px state layer circle around an 18px (checkbox) / 20px (radio) control, scaled to the rect.
    const QRectF rect = QRectF(option->rect);
    const qreal size = std::min(rect.width(), rect.height());
    const QRectF box(rect.center().x() - size / 2, rect.center().y() - size / 2, size, size);
    const QRectF control = box.adjusted(size * 0.05, size * 0.05, -size * 0.05, -size * 0.05);

    QPainterPath halo;
    halo.addEllipse(box.adjusted(-size * 0.4, -size * 0.4, size * 0.4, size * 0.4));
    stateLayer(painter, option, halo, (on || partial) ? r.primary : r.onSurface);

    if (radio) {
        painter->setPen(QPen(on ? accent : idle, 2));
        painter->setBrush(Qt::NoBrush);
        painter->drawEllipse(control.adjusted(1, 1, -1, -1));
        if (on) {
            painter->setPen(Qt::NoPen);
            painter->setBrush(accent);
            const qreal dot = control.width() * 0.5;
            painter->drawEllipse(QRectF(control.center().x() - dot / 2, control.center().y() - dot / 2, dot, dot));
        }
    } else if (on || partial) {
        painter->setPen(Qt::NoPen);
        painter->setBrush(accent);
        painter->drawRoundedRect(control, cornerExtraSmall, cornerExtraSmall);
        QPen mark(enabled ? r.onPrimary : r.surface, 2);
        mark.setCapStyle(Qt::RoundCap);
        mark.setJoinStyle(Qt::RoundJoin);
        painter->setPen(mark);
        const QPointF c = control.center();
        const qreal s = control.width() * 0.28;
        if (partial) {
            painter->drawLine(c + QPointF(-s, 0), c + QPointF(s, 0));
        } else {
            painter->setBrush(Qt::NoBrush);
            painter->drawPath(checkMark(control));
        }
    } else {
        painter->setPen(QPen(idle, 2));
        painter->setBrush(Qt::NoBrush);
        painter->drawRoundedRect(control.adjusted(1, 1, -1, -1), cornerExtraSmall, cornerExtraSmall);
    }
    painter->restore();
}

// ---- slider -------------------------------------------------------------------

void MaterialGlassStyle::drawSlider(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const
{
    const auto *slider = qstyleoption_cast<const QStyleOptionSlider *>(option);
    if (!slider) {
        return;
    }
    const Roles r(option->palette);
    const bool enabled = option->state & State_Enabled;
    const bool horizontal = slider->orientation == Qt::Horizontal;
    const QColor active = enabled ? r.primary : withAlpha(r.onSurface, disabledContent);
    const QColor inactive = enabled ? r.track : withAlpha(r.onSurface, disabledContainer);

    const QRect handleRect = subControlRect(CC_Slider, option, SC_SliderHandle, widget);
    const QRect grooveRect = subControlRect(CC_Slider, option, SC_SliderGroove, widget);

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    // M3 Expressive slider: 16px track, 6px gaps around a 4px handle bar.
    constexpr qreal trackThickness = 16;
    constexpr qreal gap = 6;
    constexpr qreal handleThickness = 4;

    const QPointF handleCenter = QRectF(handleRect).center();
    QRectF before, after, handle;
    if (horizontal) {
        const qreal y = grooveRect.center().y() - trackThickness / 2;
        before = QRectF(grooveRect.left(), y, handleCenter.x() - gap - grooveRect.left(), trackThickness);
        after = QRectF(handleCenter.x() + gap, y, grooveRect.right() - handleCenter.x() - gap, trackThickness);
        handle = QRectF(handleCenter.x() - handleThickness / 2, grooveRect.center().y() - 14, handleThickness, 28);
    } else {
        const qreal x = grooveRect.center().x() - trackThickness / 2;
        // Vertical sliders grow upward: the active part is below the handle.
        after = QRectF(x, grooveRect.top(), trackThickness, handleCenter.y() - gap - grooveRect.top());
        before = QRectF(x, handleCenter.y() + gap, trackThickness, grooveRect.bottom() - handleCenter.y() - gap);
        handle = QRectF(grooveRect.center().x() - 14, handleCenter.y() - handleThickness / 2, 28, handleThickness);
    }
    painter->setPen(Qt::NoPen);
    if (before.width() > 0 && before.height() > 0) {
        painter->setBrush(active);
        painter->drawRoundedRect(before, trackThickness / 2, trackThickness / 2);
    }
    if (after.width() > 0 && after.height() > 0) {
        painter->setBrush(inactive);
        painter->drawRoundedRect(after, trackThickness / 2, trackThickness / 2);
        // Stop indicator at the end of the inactive track.
        painter->setBrush(active);
        const QPointF stop = horizontal ? QPointF(after.right() - trackThickness / 2, after.center().y())
                                        : QPointF(after.center().x(), after.top() + trackThickness / 2);
        painter->drawEllipse(stop, 2, 2);
    }

    // Handle bar; it narrows while dragged (M3 Expressive).
    const bool dragging = (option->activeSubControls & SC_SliderHandle) && (option->state & State_Sunken);
    QRectF bar = handle;
    if (dragging) {
        bar = horizontal ? bar.adjusted(0.5, 0, -0.5, 0) : bar.adjusted(0, 0.5, 0, -0.5);
    }
    painter->setBrush(active);
    painter->drawRoundedRect(bar, handleThickness / 2, handleThickness / 2);

    if ((option->state & State_HasFocus) && (option->state & State_KeyboardFocusChange)) {
        painter->setPen(QPen(r.primary, 2));
        painter->setBrush(Qt::NoBrush);
        painter->drawRoundedRect(bar.adjusted(-3, -3, 3, 3), 4, 4);
    }
    painter->restore();
}

// ---- progress bar -------------------------------------------------------------

void MaterialGlassStyle::drawProgressBar(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    const auto *bar = qstyleoption_cast<const QStyleOptionProgressBar *>(option);
    if (!bar) {
        return;
    }
    const Roles r(option->palette);
    const bool horizontal = bar->state & State_Horizontal;
    constexpr qreal thickness = 4;
    constexpr qreal gap = 4;

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);

    const QRectF rect = QRectF(option->rect);
    const QRectF track = horizontal ? QRectF(rect.left(), rect.center().y() - thickness / 2, rect.width(), thickness)
                                    : QRectF(rect.center().x() - thickness / 2, rect.top(), thickness, rect.height());
    const qreal length = horizontal ? track.width() : track.height();

    const qreal range = qreal(bar->maximum) - bar->minimum;
    if (range <= 0) {
        // Busy indicator: a static segment (Breeze animates it; this keeps M3 colors).
        painter->setBrush(r.track);
        painter->drawRoundedRect(track, thickness / 2, thickness / 2);
        painter->setBrush(r.primary);
        const QRectF seg = horizontal ? QRectF(track.left() + length * 0.3, track.top(), length * 0.4, thickness)
                                      : QRectF(track.left(), track.top() + length * 0.3, thickness, length * 0.4);
        painter->drawRoundedRect(seg, thickness / 2, thickness / 2);
        painter->restore();
        return;
    }

    const qreal progress = std::clamp((bar->progress - bar->minimum) / range, 0.0, 1.0);
    const qreal filled = length * progress;
    QRectF activePart, rest;
    if (horizontal) {
        const bool rtl = bar->invertedAppearance != (bar->direction == Qt::RightToLeft);
        activePart = rtl ? QRectF(track.right() - filled, track.top(), filled, thickness)
                         : QRectF(track.left(), track.top(), filled, thickness);
        rest = rtl ? QRectF(track.left(), track.top(), std::max(0.0, length - filled - gap), thickness)
                   : QRectF(track.left() + filled + gap, track.top(), std::max(0.0, length - filled - gap), thickness);
    } else {
        activePart = QRectF(track.left(), track.bottom() - filled, thickness, filled);
        rest = QRectF(track.left(), track.top(), thickness, std::max(0.0, length - filled - gap));
    }
    if (rest.width() > 0 && rest.height() > 0) {
        painter->setBrush(r.track);
        painter->drawRoundedRect(rest, thickness / 2, thickness / 2);
    }
    if (filled > 0) {
        painter->setBrush(r.primary);
        painter->drawRoundedRect(activePart, thickness / 2, thickness / 2);
    }
    painter->restore();

    if (bar->textVisible && horizontal) {
        QStyleOptionProgressBar label = *bar;
        label.rect = option->rect.adjusted(0, 0, 0, -int(thickness) - 4);
        QProxyStyle::drawControl(CE_ProgressBarLabel, &label, painter, widget);
    }
}

// ---- item views ---------------------------------------------------------------

void MaterialGlassStyle::drawItemViewItem(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    Q_UNUSED(widget)
    const Roles r(option->palette);
    const bool selected = option->state & State_Selected;
    const bool hovered = (option->state & State_MouseOver) && (option->state & State_Enabled);
    if (!selected && !hovered) {
        return;
    }

    QRectF rect = QRectF(option->rect).adjusted(2, 1, -2, -1);
    if (const auto *item = qstyleoption_cast<const QStyleOptionViewItem *>(option)) {
        // Rows of a multi-column view are drawn per cell: round only the outer ends.
        if (item->viewItemPosition == QStyleOptionViewItem::Middle) {
            rect.adjust(-2, 0, 2, 0);
        } else if (item->viewItemPosition == QStyleOptionViewItem::Beginning) {
            rect.adjust(0, 0, 2, 0);
        } else if (item->viewItemPosition == QStyleOptionViewItem::End) {
            rect.adjust(-2, 0, 0, 0);
        }
    }

    // Pill for list rows (M3 navigation drawer indicator), "large" corners for big grid cells.
    const qreal radius = rect.height() <= 48 ? rect.height() / 2 : 16;

    QColor fill;
    if (selected) {
        fill = (option->state & State_Active) ? r.tonal : mix(r.tonal, r.surface, 0.4);
        if (hovered) {
            fill = mix(fill, r.onSurface, hoverLayer);
        }
    } else {
        fill = withAlpha(r.onSurface, hoverLayer);
    }

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);
    painter->setBrush(fill);

    if (const auto *item = qstyleoption_cast<const QStyleOptionViewItem *>(option);
        item && (item->viewItemPosition == QStyleOptionViewItem::Middle || item->viewItemPosition == QStyleOptionViewItem::Beginning
                 || item->viewItemPosition == QStyleOptionViewItem::End)) {
        // Draw a full pill clipped to this cell, so adjacent cells join seamlessly.
        QRectF whole = rect;
        if (item->viewItemPosition != QStyleOptionViewItem::Beginning) {
            whole.setLeft(whole.left() - rect.height());
        }
        if (item->viewItemPosition != QStyleOptionViewItem::End) {
            whole.setRight(whole.right() + rect.height());
        }
        painter->setClipRect(option->rect);
        painter->drawRoundedRect(whole, radius, radius);
    } else {
        painter->drawRoundedRect(rect, radius, radius);
    }
    painter->restore();
}

// ---- tab bars -----------------------------------------------------------------

void MaterialGlassStyle::drawTab(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    const auto *tab = qstyleoption_cast<const QStyleOptionTab *>(option);
    if (!tab) {
        QProxyStyle::drawControl(CE_TabBarTab, option, painter, widget);
        return;
    }
    const Roles r(option->palette);
    const bool selected = option->state & State_Selected;

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    const QRectF rect = QRectF(option->rect).adjusted(2, 3, -2, -3);
    const QPainterPath shape = roundedRect(rect, rect.height() / 2);
    if (selected) {
        painter->fillPath(shape, r.tonal);
    }
    stateLayer(painter, option, shape, r.onSurface);
    painter->restore();

    QStyleOptionTab label = *tab;
    label.palette.setColor(QPalette::WindowText, selected ? r.onTonal : r.onSurfaceVariant);
    label.palette.setColor(QPalette::ButtonText, selected ? r.onTonal : r.onSurfaceVariant);
    QProxyStyle::drawControl(CE_TabBarTabLabel, &label, painter, widget);
}

// ---- scroll bars --------------------------------------------------------------

void MaterialGlassStyle::drawScrollBar(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const
{
    const auto *bar = qstyleoption_cast<const QStyleOptionSlider *>(option);
    if (!bar) {
        return;
    }
    const Roles r(option->palette);
    const bool horizontal = bar->orientation == Qt::Horizontal;
    const bool hovered = option->state & State_MouseOver;
    const bool dragging = (option->activeSubControls & SC_ScrollBarSlider) && (option->state & State_Sunken);

    const QRect slider = subControlRect(CC_ScrollBar, option, SC_ScrollBarSlider, widget);
    if (!slider.isValid() || bar->minimum == bar->maximum) {
        return;
    }

    // Thin pill without a track; it widens while hovered or dragged.
    const qreal thickness = (hovered || dragging) ? 8 : 4;
    QRectF thumb = QRectF(slider);
    if (horizontal) {
        thumb = QRectF(thumb.left() + 2, thumb.center().y() - thickness / 2, thumb.width() - 4, thickness);
    } else {
        thumb = QRectF(thumb.center().x() - thickness / 2, thumb.top() + 2, thickness, thumb.height() - 4);
    }

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);
    painter->setPen(Qt::NoPen);
    painter->setBrush(withAlpha(r.onSurfaceVariant, dragging ? 0.7 : hovered ? 0.55 : 0.35));
    painter->drawRoundedRect(thumb, thickness / 2, thickness / 2);
    painter->restore();
}

// ---- frames -------------------------------------------------------------------

void MaterialGlassStyle::drawFrame(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    const auto *frame = qstyleoption_cast<const QStyleOptionFrame *>(option);
    if (!frame) {
        QProxyStyle::drawControl(CE_ShapedFrame, option, painter, widget);
        return;
    }
    const Roles r(option->palette);
    switch (frame->frameShape) {
    case QFrame::HLine:
    case QFrame::VLine: {
        // M3 divider: 1px "outline variant".
        painter->save();
        painter->setPen(QPen(mix(r.outline, r.surface, 0.55), 1));
        const QRect rect = option->rect;
        if (frame->frameShape == QFrame::HLine) {
            painter->drawLine(rect.left(), rect.center().y(), rect.right(), rect.center().y());
        } else {
            painter->drawLine(rect.center().x(), rect.top(), rect.center().x(), rect.bottom());
        }
        painter->restore();
        return;
    }
    case QFrame::Box: {
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        painter->setPen(QPen(mix(r.outline, r.surface, 0.55), 1));
        painter->setBrush(Qt::NoBrush);
        painter->drawRoundedRect(QRectF(option->rect).adjusted(0.5, 0.5, -0.5, -0.5), cornerMedium, cornerMedium);
        painter->restore();
        return;
    }
    case QFrame::StyledPanel:
    case QFrame::Panel:
    case QFrame::WinPanel:
        // No hard panel frames: M3 separates regions by surface tone, not by lines.
        return;
    default:
        QProxyStyle::drawControl(CE_ShapedFrame, option, painter, widget);
    }
}

void MaterialGlassStyle::drawComboBox(const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const
{
    const auto *cb = qstyleoption_cast<const QStyleOptionComboBox *>(option);
    if (!cb) {
        QProxyStyle::drawComplexControl(CC_ComboBox, option, painter, widget);
        return;
    }

    const Roles r(option->palette);
    const bool enabled = option->state & State_Enabled;
    const bool focused = (option->state & State_HasFocus) || (option->state & State_On);
    const bool hovered = option->state & State_MouseOver;

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    const QRectF rect = QRectF(option->rect).adjusted(1, 1, -1, -1);
    const QPainterPath shape = roundedRect(rect, cornerMedium);

    if (cb->frame) {
        painter->fillPath(shape, enabled ? option->palette.color(QPalette::Base)
                                         : withAlpha(r.onSurface, 0.04));
        if (!cb->editable) {
            stateLayer(painter, option, shape, r.onSurface);
        }
        const QColor borderColor = !enabled ? withAlpha(r.onSurface, disabledContainer)
                                 : focused  ? r.primary
                                 : hovered  ? r.onSurface
                                            : r.outline;
        painter->setPen(QPen(borderColor, focused ? 2.0 : 1.0));
        painter->setBrush(Qt::NoBrush);
        painter->drawRoundedRect(rect.adjusted(0.5, 0.5, -0.5, -0.5), cornerMedium, cornerMedium);
    } else if (!cb->editable) {
        stateLayer(painter, option, shape, r.onSurface);
    }

    // Crisp vector dropdown chevron inside SC_ComboBoxArrow.
    if (cb->subControls & SC_ComboBoxArrow) {
        const QRect arrowRect = subControlRect(CC_ComboBox, cb, SC_ComboBoxArrow, widget);
        const QPointF c = QRectF(arrowRect).center();
        const qreal halfW = 4.2;
        const qreal halfH = 2.2;
        QPainterPath chevron;
        chevron.moveTo(c.x() - halfW, c.y() - halfH);
        chevron.lineTo(c.x(), c.y() + halfH);
        chevron.lineTo(c.x() + halfW, c.y() - halfH);
        const QColor chevronColor = !enabled ? withAlpha(r.onSurface, disabledContent)
                                  : focused  ? r.primary
                                             : r.onSurfaceVariant;
        painter->setPen(QPen(chevronColor, 1.75, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        painter->setBrush(Qt::NoBrush);
        painter->drawPath(chevron);
    }

    painter->restore();
}

void MaterialGlassStyle::drawMenuItem(const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(option);
    if (!mi) {
        QProxyStyle::drawControl(CE_MenuItem, option, painter, widget);
        return;
    }

    const Roles r(option->palette);

    if (mi->menuItemType == QStyleOptionMenuItem::Separator) {
        painter->save();
        const qreal y = option->rect.center().y() + 0.5;
        painter->setPen(QPen(withAlpha(r.outline, 0.30), 1.0));
        painter->drawLine(QPointF(option->rect.left() + 12, y), QPointF(option->rect.right() - 12, y));
        painter->restore();
        return;
    }

    if (mi->menuItemType == QStyleOptionMenuItem::EmptyArea) {
        return;
    }

    const bool enabled = mi->state & State_Enabled;
    const bool selected = (mi->state & State_Selected) && enabled;

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    // M3 pill-rounded tonal highlight for hovered/selected menu item.
    const QRectF itemRect = QRectF(option->rect).adjusted(6, 2, -6, -2);
    if (selected) {
        painter->fillPath(roundedRect(itemRect, cornerSmall), r.tonal);
    }

    const QColor fg = !enabled  ? withAlpha(r.onSurface, disabledContent)
                    : selected  ? r.onTonal
                                : r.onSurface;
    const QColor secondaryFg = !enabled ? withAlpha(r.onSurface, disabledContent)
                             : selected ? withAlpha(r.onTonal, 0.78)
                                        : r.onSurfaceVariant;

    int left = option->rect.left() + 14;
    const int right = option->rect.right() - 14;
    // Not rect.center(): QRect's center rounds down, which put icons 1 px high.
    const int cy = option->rect.top() + option->rect.height() / 2;

    // Check indicator or icon.
    const int iconSize = std::max(16, mi->maxIconWidth);
    const bool hasIconColumn = mi->menuHasCheckableItems || mi->maxIconWidth > 0 || !mi->icon.isNull();
    if (hasIconColumn) {
        const QRect iconRect(left, cy - 8, 16, 16);
        if (mi->checkType != QStyleOptionMenuItem::NotCheckable && mi->checked) {
            if (mi->checkType == QStyleOptionMenuItem::Exclusive) {
                painter->setBrush(selected ? r.onTonal : r.primary);
                painter->setPen(Qt::NoPen);
                painter->drawEllipse(QRectF(iconRect).center(), 4.0, 4.0);
            } else {
                painter->setPen(QPen(selected ? r.onTonal : r.primary, 2.0, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
                painter->setBrush(Qt::NoBrush);
                painter->drawPath(checkMark(QRectF(iconRect)));
            }
        } else if (!mi->icon.isNull()) {
            const QIcon::Mode mode = !enabled ? QIcon::Disabled
                                   : selected ? QIcon::Active
                                              : QIcon::Normal;
            mi->icon.paint(painter, iconRect, Qt::AlignCenter, mode, mi->checked ? QIcon::On : QIcon::Off);
        }
        left += std::max(24, iconSize + 8);
    }

    // Submenu chevron on the right.
    int textRight = right;
    if (mi->menuItemType == QStyleOptionMenuItem::SubMenu) {
        const qreal cx = right - 4.0;
        QPainterPath arrow;
        arrow.moveTo(cx - 2.5, cy - 4.0);
        arrow.lineTo(cx + 2.5, cy);
        arrow.lineTo(cx - 2.5, cy + 4.0);
        painter->setPen(QPen(secondaryFg, 1.6, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        painter->setBrush(Qt::NoBrush);
        painter->drawPath(arrow);
        textRight -= 16;
    }

    // Split label and shortcut ("\t").
    const int tabIdx = mi->text.indexOf(QLatin1Char('\t'));
    const QString label = tabIdx >= 0 ? mi->text.left(tabIdx) : mi->text;
    const QString shortcut = tabIdx >= 0 ? mi->text.mid(tabIdx + 1) : QString();

    painter->setFont(mi->font);
    if (!shortcut.isEmpty()) {
        const int shortcutW = mi->fontMetrics.horizontalAdvance(shortcut);
        const QRect shortcutRect(textRight - shortcutW, option->rect.top(), shortcutW, option->rect.height());
        painter->setPen(secondaryFg);
        painter->drawText(shortcutRect, Qt::AlignRight | Qt::AlignVCenter | Qt::TextSingleLine, shortcut);
        textRight -= shortcutW + 16;
    }

    const QRect textRect(left, option->rect.top(), std::max(0, textRight - left), option->rect.height());
    painter->setPen(fg);
    const int flags = Qt::AlignLeft | Qt::AlignVCenter | Qt::TextSingleLine
                    | (styleHint(SH_UnderlineShortcut, mi, widget) ? Qt::TextShowMnemonic : Qt::TextHideMnemonic);
    painter->drawText(textRect, flags, label);

    painter->restore();
}

// ---- dispatch -----------------------------------------------------------------

void MaterialGlassStyle::drawControl(ControlElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    switch (element) {
    case CE_PushButton:
        drawPushButton(option, painter, widget);
        return;
    case CE_CheckBox:
    case CE_RadioButton: {
        const bool radio = element == CE_RadioButton;
        QStyleOption indicator = *option;
        indicator.rect = subElementRect(radio ? SE_RadioButtonIndicator : SE_CheckBoxIndicator, option, widget);
        drawCheckIndicator(&indicator, painter, radio);
        if (const auto *button = qstyleoption_cast<const QStyleOptionButton *>(option)) {
            QStyleOptionButton label = *button;
            label.rect = subElementRect(radio ? SE_RadioButtonContents : SE_CheckBoxContents, option, widget);
            QProxyStyle::drawControl(radio ? CE_RadioButtonLabel : CE_CheckBoxLabel, &label, painter, widget);
        }
        return;
    }
    case CE_ProgressBar:
        drawProgressBar(option, painter, widget);
        return;
    case CE_TabBarTab:
        drawTab(option, painter, widget);
        return;
    case CE_ItemViewItem: {
        // drawItemViewItem paints selected rows with the tonal container rather than solid primary;
        // adjust HighlightedText to onTonal so selected labels stay high-contrast in light mode.
        if (const auto *vopt = qstyleoption_cast<const QStyleOptionViewItem *>(option)) {
            QStyleOptionViewItem adjusted = *vopt;
            const Roles r(option->palette);
            adjusted.palette.setColor(QPalette::HighlightedText, r.onTonal);
            QProxyStyle::drawControl(element, &adjusted, painter, widget);
            return;
        }
        QProxyStyle::drawControl(element, option, painter, widget);
        return;
    }
    case CE_ShapedFrame:
        drawFrame(option, painter, widget);
        return;
    case CE_MenuItem:
        drawMenuItem(option, painter, widget);
        return;
    default:
        QProxyStyle::drawControl(element, option, painter, widget);
    }
}

void MaterialGlassStyle::drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const
{
    switch (element) {
    case PE_IndicatorCheckBox:
        drawCheckIndicator(option, painter, false);
        return;
    case PE_IndicatorRadioButton:
        drawCheckIndicator(option, painter, true);
        return;
    case PE_PanelItemViewItem:
        drawItemViewItem(option, painter, widget);
        return;
    case PE_PanelButtonTool: {
        const Roles r(option->palette);
        const bool enabled = option->state & State_Enabled;
        const bool checked = (option->state & State_On) && enabled;
        const bool hovered = (option->state & State_MouseOver) && enabled;
        const bool pressed = (option->state & State_Sunken) && enabled;
        if (!checked && !hovered && !pressed) {
            return;
        }
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        const QRectF rect = QRectF(option->rect).adjusted(2, 2, -2, -2);
        const qreal radius = std::min(rect.width(), rect.height()) / 2.0;
        const QPainterPath shape = roundedRect(rect, radius);
        if (checked) {
            painter->fillPath(shape, r.tonal);
        }
        stateLayer(painter, option, shape, checked ? r.onTonal : r.onSurface);
        painter->restore();
        return;
    }
    case PE_FrameFocusRect:
        // Avoid legacy dotted focus rectangles in views and toolbars.
        return;
    case PE_FrameTabBarBase:
    case PE_FrameTabWidget:
        // Pill tabs float on the window surface: no tab bar base line, no tab widget frame.
        return;
    case PE_PanelLineEdit: {
        // Outlined M3 text field. Frameless line edits (e.g. inside spin boxes) keep Breeze.
        const auto *frame = qstyleoption_cast<const QStyleOptionFrame *>(option);
        if (!frame || frame->lineWidth <= 0) {
            QProxyStyle::drawPrimitive(element, option, painter, widget);
            return;
        }
        const Roles r(option->palette);
        const bool enabled = option->state & State_Enabled;
        const bool focused = option->state & State_HasFocus;
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        const QRectF rect = QRectF(option->rect).adjusted(1, 1, -1, -1);
        painter->setBrush(option->palette.color(QPalette::Base));
        painter->setPen(QPen(!enabled  ? withAlpha(r.onSurface, disabledContainer)
                             : focused ? r.primary
                                       : (option->state & State_MouseOver) ? r.onSurface
                                                                           : r.outline,
                             focused ? 2 : 1));
        painter->drawRoundedRect(rect.adjusted(0.5, 0.5, -0.5, -0.5), cornerMedium, cornerMedium);
        painter->restore();
        return;
    }
    case PE_PanelMenu: {
        const Roles r(option->palette);
        painter->save();
        painter->setRenderHint(QPainter::Antialiasing);
        const QRectF rect = QRectF(option->rect).adjusted(0.5, 0.5, -0.5, -0.5);
        const QColor menuSurface = mix(r.surface, r.onSurface, 0.04);
        painter->setBrush(menuSurface);
        painter->setPen(QPen(withAlpha(r.outline, 0.35), 1.0));
        painter->drawRoundedRect(rect, cornerMedium, cornerMedium);
        painter->restore();
        return;
    }
    case PE_FrameMenu:
        return;
    default:
        QProxyStyle::drawPrimitive(element, option, painter, widget);
    }
}

void MaterialGlassStyle::drawComplexControl(ComplexControl control, const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const
{
    if (control == CC_Slider) {
        drawSlider(option, painter, widget);
        return;
    }
    if (control == CC_ScrollBar) {
        drawScrollBar(option, painter, widget);
        return;
    }
    if (control == CC_ComboBox) {
        drawComboBox(option, painter, widget);
        return;
    }
    QProxyStyle::drawComplexControl(control, option, painter, widget);
}

int MaterialGlassStyle::pixelMetric(PixelMetric metric, const QStyleOption *option, const QWidget *widget) const
{
    switch (metric) {
    case PM_SliderThickness:
        return 32;
    case PM_SliderLength:
        return 16;
    case PM_SliderControlThickness:
        return 28;
    case PM_IndicatorWidth:
    case PM_IndicatorHeight:
    case PM_ExclusiveIndicatorWidth:
    case PM_ExclusiveIndicatorHeight:
        return 20;
    default:
        return QProxyStyle::pixelMetric(metric, option, widget);
    }
}

QSize MaterialGlassStyle::sizeFromContents(ContentsType type, const QStyleOption *option, const QSize &size, const QWidget *widget) const
{
    QSize result = QProxyStyle::sizeFromContents(type, option, size, widget);
    switch (type) {
    case CT_PushButton:
        // Pill buttons need room for the rounded ends (M3: 24dp side padding, 40dp height;
        // desktop density keeps 36px).
        result.rwidth() += 16;
        result.setHeight(std::max(result.height(), 36));
        break;
    case CT_LineEdit:
        result.setHeight(std::max(result.height(), 36));
        break;
    case CT_ComboBox:
        result.rwidth() += 12;
        result.setHeight(std::max(result.height(), 36));
        break;
    case CT_MenuItem:
        if (const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(option)) {
            if (mi->menuItemType == QStyleOptionMenuItem::Separator) {
                result.setHeight(10);
            } else {
                result.rwidth() += 24;
                result.setHeight(std::max(result.height(), 34));
            }
        }
        break;
    default:
        break;
    }
    return result;
}

QRect MaterialGlassStyle::subControlRect(ComplexControl control, const QStyleOptionComplex *option, SubControl subControl, const QWidget *widget) const
{
    if (control == CC_Slider) {
        const auto *slider = qstyleoption_cast<const QStyleOptionSlider *>(option);
        if (slider && (subControl == SC_SliderGroove || subControl == SC_SliderHandle)) {
            const bool horizontal = slider->orientation == Qt::Horizontal;
            const QRect r = option->rect;
            const int handleLength = pixelMetric(PM_SliderLength, option, widget);
            const QRect groove = horizontal ? QRect(r.left() + 2, r.top(), r.width() - 4, r.height())
                                            : QRect(r.left(), r.top() + 2, r.width(), r.height() - 4);
            if (subControl == SC_SliderGroove) {
                return groove;
            }
            const int span = (horizontal ? groove.width() : groove.height()) - handleLength;
            const int pos = sliderPositionFromValue(slider->minimum, slider->maximum, slider->sliderPosition, span,
                                                    horizontal ? slider->upsideDown : !slider->upsideDown);
            return horizontal ? QRect(groove.left() + pos, groove.top(), handleLength, groove.height())
                              : QRect(groove.left(), groove.top() + pos, groove.width(), handleLength);
        }
    }
    return QProxyStyle::subControlRect(control, option, subControl, widget);
}
