/*
    SPDX-FileCopyrightText: 2026 Material Glass contributors
    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "decoration.h"
#include "button.h"

#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/DecorationSettings>

#include <KColorScheme>
#include <KPluginFactory>

#include <QFontMetricsF>
#include <QImage>
#include <QPainter>
#include <QPainterPath>

K_PLUGIN_FACTORY_WITH_JSON(MaterialGlassDecorationFactory, "materialglass.json", registerPlugin<MaterialGlass::Decoration>();)

namespace MaterialGlass
{

namespace
{

// M3 elevation as a decoration shadow. Level 3 (active) and level 1 (inactive).
struct Elevation {
    int size;      // blur extent in px
    int offsetY;   // key light from above
    qreal alpha;
};
constexpr Elevation activeElevation{24, 4, 0.32};
constexpr Elevation inactiveElevation{12, 1, 0.18};

// Cheap gaussian-like blur: scale down and back up with smooth filtering, twice.
QImage softened(const QImage &image, int radius)
{
    QImage result = image;
    const int factor = std::max(2, radius / 3);
    for (int pass = 0; pass < 2; ++pass) {
        const QImage small = result.scaled(std::max(1, result.width() / factor), std::max(1, result.height() / factor),
                                           Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
        result = small.scaled(result.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    }
    return result;
}

std::shared_ptr<KDecoration3::DecorationShadow> makeShadow(const Elevation &e, qreal radius)
{
    const int extent = e.size + int(radius);
    const QSize size(2 * extent + 1, 2 * extent + 1);

    QImage image(size, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    {
        QPainter p(&image);
        p.setRenderHint(QPainter::Antialiasing);
        p.setPen(Qt::NoPen);
        p.setBrush(QColor(0, 0, 0, int(255 * e.alpha)));
        const QRectF box(e.size, e.size, size.width() - 2 * e.size, size.height() - 2 * e.size);
        p.drawRoundedRect(box, radius, radius);
    }
    image = softened(image, e.size);

    // Cut out the window shape so translucent windows don't show the shadow through.
    {
        QPainter p(&image);
        p.setRenderHint(QPainter::Antialiasing);
        p.setCompositionMode(QPainter::CompositionMode_DestinationOut);
        p.setPen(Qt::NoPen);
        p.setBrush(Qt::black);
        const QRectF box(e.size, e.size - e.offsetY, size.width() - 2 * e.size, size.height() - 2 * e.size);
        p.drawRoundedRect(box, radius, radius);
    }

    auto shadow = std::make_shared<KDecoration3::DecorationShadow>();
    shadow->setShadow(image);
    shadow->setPadding(QMarginsF(e.size, e.size - e.offsetY, e.size, e.size + e.offsetY));
    shadow->setInnerShadowRect(QRectF(extent, extent, 1, 1));
    return shadow;
}

} // namespace

Decoration::Decoration(QObject *parent, const QVariantList &args)
    : KDecoration3::Decoration(parent, args)
{
}

Decoration::~Decoration() = default;

bool Decoration::init()
{
    m_leftButtons = std::make_unique<KDecoration3::DecorationButtonGroup>(KDecoration3::DecorationButtonGroup::Position::Left,
                                                                          this, &Button::create);
    m_rightButtons = std::make_unique<KDecoration3::DecorationButtonGroup>(KDecoration3::DecorationButtonGroup::Position::Right,
                                                                           this, &Button::create);
    m_leftButtons->setSpacing(buttonSpacing);
    m_rightButtons->setSpacing(buttonSpacing);

    auto *w = window();
    connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, &Decoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this] { update(); });
    connect(w, &KDecoration3::DecoratedWindow::paletteChanged, this, [this] { update(); });
    connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this] {
        updateShadow();
        update();
    });
    connect(w, &KDecoration3::DecoratedWindow::maximizedChanged, this, &Decoration::updateShape);
    connect(w, &KDecoration3::DecoratedWindow::adjacentScreenEdgesChanged, this, &Decoration::updateShape);
    connect(settings().get(), &KDecoration3::DecorationSettings::reconfigured, this, &Decoration::updateLayout);
    connect(m_leftButtons.get(), &KDecoration3::DecorationButtonGroup::geometryChanged, this, &Decoration::updateLayout);
    connect(m_rightButtons.get(), &KDecoration3::DecorationButtonGroup::geometryChanged, this, &Decoration::updateLayout);

    updateLayout();
    updateShape();
    updateShadow();
    return true;
}

bool Decoration::isFlush() const
{
    const auto *w = window();
    return w->isMaximized() || w->adjacentScreenEdges() != Qt::Edges();
}

void Decoration::updateLayout()
{
    const qreal width = window()->width();
    setBorders(QMarginsF(0, titleBarHeight, 0, 0));
    // Invisible resize handles around the window.
    setResizeOnlyBorders(isFlush() ? QMarginsF() : QMarginsF(6, 6, 6, 6));
    setTitleBar(QRectF(0, 0, width, titleBarHeight));

    const qreal y = (titleBarHeight - buttonSize) / 2;
    m_leftButtons->setPos(QPointF(sideMargin, y));
    m_rightButtons->setPos(QPointF(width - sideMargin - m_rightButtons->geometry().width(), y));
    update();
}

void Decoration::updateShape()
{
    // Square corners where the window meets the screen edge, rounded everywhere else.
    setBorderRadius(isFlush() ? KDecoration3::BorderRadius() : KDecoration3::BorderRadius(cornerRadius));
    setOpaque(isFlush());
    updateLayout();
    updateShadow();
}

void Decoration::updateShadow()
{
    if (isFlush()) {
        setShadow(nullptr);
        return;
    }
    static std::shared_ptr<KDecoration3::DecorationShadow> active;
    static std::shared_ptr<KDecoration3::DecorationShadow> inactive;
    if (!active) {
        active = makeShadow(activeElevation, cornerRadius);
        inactive = makeShadow(inactiveElevation, cornerRadius);
    }
    setShadow(window()->isActive() ? active : inactive);
}

QColor Decoration::titleBarColor() const
{
    const auto group = window()->isActive() ? KDecoration3::ColorGroup::Active : KDecoration3::ColorGroup::Inactive;
    return window()->color(group, KDecoration3::ColorRole::TitleBar);
}

QColor Decoration::foregroundColor() const
{
    const auto group = window()->isActive() ? KDecoration3::ColorGroup::Active : KDecoration3::ColorGroup::Inactive;
    return window()->color(group, KDecoration3::ColorRole::Foreground);
}

QColor Decoration::containerColor() const
{
    // Material Glass maps KDE's Button background to M3 "surface container highest".
    return window()->palette().color(QPalette::Button);
}

QColor Decoration::errorColor() const
{
    return KColorScheme(QPalette::Active, KColorScheme::Window).foreground(KColorScheme::NegativeText).color();
}

QColor Decoration::onErrorColor() const
{
    // M3 "on error": dark on the light error tone of dark themes, white otherwise.
    return errorColor().lightnessF() > 0.6 ? QColor(0x69, 0x00, 0x05) : QColor(Qt::white);
}

void Decoration::paint(QPainter *painter, const QRectF &repaintArea)
{
    painter->save();
    painter->setRenderHint(QPainter::Antialiasing);

    // Title bar: same surface as the window's toolbar, no separator.
    painter->fillRect(QRectF(0, 0, size().width(), titleBarHeight), titleBarColor());

    // Caption: M3 "title small" weight, left aligned like an M3 small top app bar.
    QFont font = settings()->font();
    font.setWeight(QFont::Medium);
    painter->setFont(font);
    painter->setPen(foregroundColor());

    const qreal left = m_leftButtons->geometry().right() + 12;
    const qreal right = m_rightButtons->geometry().left() - 12;
    const QRectF captionRect(left, 0, std::max<qreal>(0, right - left), titleBarHeight);
    const QString caption = QFontMetricsF(font).elidedText(window()->caption(), Qt::ElideRight, captionRect.width());
    painter->drawText(captionRect, Qt::AlignVCenter | Qt::AlignLeft | Qt::TextSingleLine, caption);

    painter->restore();

    m_leftButtons->paint(painter, repaintArea);
    m_rightButtons->paint(painter, repaintArea);
}

} // namespace MaterialGlass

#include "decoration.moc"
