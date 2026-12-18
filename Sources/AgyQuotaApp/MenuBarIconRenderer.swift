import AppKit
import AgyQuotaCore

/// Renders high-DPI `NSImage` indicators for the macOS menu bar.
enum MenuBarIconRenderer {
    private static let barHeight: CGFloat = 18
    private static let horizontalPadding: CGFloat = 2
    private static let itemGap: CGFloat = 8

    private struct RenderedSlot {
        let percent: Int?
        let textLabel: String
        let ringBadge: String
    }

    static func render(
        snapshot: QuotaSnapshot?,
        style: MenuBarStyle,
        firstSlot: MenuBarSlot,
        secondSlot: MenuBarSlot,
        showProviderLabels: Bool,
        monochrome: Bool
    ) -> NSImage {
        let includeMetric = firstSlot.category == secondSlot.category || firstSlot.metric != secondSlot.metric
        let useMetricBadge = firstSlot.category == secondSlot.category || (!showProviderLabels && includeMetric)

        let first = RenderedSlot(
            percent: snapshot?.percent(for: firstSlot),
            textLabel: firstSlot.menuBarLabel(includeProvider: showProviderLabels, includeMetric: includeMetric),
            ringBadge: firstSlot.ringBadge(includeProvider: showProviderLabels, useMetricBadge: useMetricBadge)
        )
        let second = RenderedSlot(
            percent: snapshot?.percent(for: secondSlot),
            textLabel: secondSlot.menuBarLabel(includeProvider: showProviderLabels, includeMetric: includeMetric),
            ringBadge: secondSlot.ringBadge(includeProvider: showProviderLabels, useMetricBadge: useMetricBadge)
        )

        let image: NSImage
        switch style {
        case .ringsAndPercent:
            image = renderRingsAndPercent(
                first: first,
                second: second,
                monochrome: monochrome
            )
        case .ringsOnly:
            image = renderRingsOnly(
                first: first,
                second: second,
                monochrome: monochrome
            )
        case .numbersOnly:
            image = renderNumbersOnly(
                first: first,
                second: second,
                monochrome: monochrome
            )
        }

        image.isTemplate = monochrome
        return image
    }

    // MARK: - Styles

    private static func renderRingsAndPercent(
        first: RenderedSlot,
        second: RenderedSlot,
        monochrome: Bool
    ) -> NSImage {
        let ringSize: CGFloat = 13
        let ringTextGap: CGFloat = 4
        let font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)

        let firstValue = first.percent.map { "\($0)%" } ?? "--"
        let secondValue = second.percent.map { "\($0)%" } ?? "--"
        let firstText = first.textLabel.isEmpty ? firstValue : "\(first.textLabel) \(firstValue)"
        let secondText = second.textLabel.isEmpty ? secondValue : "\(second.textLabel) \(secondValue)"

        let firstSize = measureText(firstText, font: font)
        let secondSize = measureText(secondText, font: font)

        let totalWidth = ceil(
            horizontalPadding * 2
            + ringSize + ringTextGap + firstSize.width
            + itemGap
            + ringSize + ringTextGap + secondSize.width
        )

        return NSImage(size: NSSize(width: totalWidth, height: barHeight), flipped: false) { _ in
            let textColor = primaryTextColor(monochrome: monochrome)
            var x = horizontalPadding

            let firstRingRect = NSRect(
                x: x,
                y: (barHeight - ringSize) / 2.0,
                width: ringSize,
                height: ringSize
            )
            drawRing(in: firstRingRect, percent: first.percent, lineWidth: 2.2, monochrome: monochrome)
            x += ringSize + ringTextGap

            drawText(
                firstText,
                at: NSPoint(x: x, y: (barHeight - firstSize.height) / 2.0),
                font: font,
                color: textColor
            )
            x += firstSize.width + itemGap

            let secondRingRect = NSRect(
                x: x,
                y: (barHeight - ringSize) / 2.0,
                width: ringSize,
                height: ringSize
            )
            drawRing(in: secondRingRect, percent: second.percent, lineWidth: 2.2, monochrome: monochrome)
            x += ringSize + ringTextGap

            drawText(
                secondText,
                at: NSPoint(x: x, y: (barHeight - secondSize.height) / 2.0),
                font: font,
                color: textColor
            )

            return true
        }
    }

    private static func renderRingsOnly(
        first: RenderedSlot,
        second: RenderedSlot,
        monochrome: Bool
    ) -> NSImage {
        let ringSize: CGFloat = 15
        let ringGap: CGFloat = 6
        let letterFont = NSFont.systemFont(ofSize: 7.5, weight: .bold)
        let totalWidth = ceil(horizontalPadding * 2 + ringSize * 2 + ringGap)

        return NSImage(size: NSSize(width: totalWidth, height: barHeight), flipped: false) { _ in
            let textColor = primaryTextColor(monochrome: monochrome)
            let y = (barHeight - ringSize) / 2.0

            let firstRect = NSRect(x: horizontalPadding, y: y, width: ringSize, height: ringSize)
            drawRing(in: firstRect, percent: first.percent, lineWidth: 2.1, monochrome: monochrome)
            if !first.ringBadge.isEmpty {
                drawCenteredText(first.ringBadge, in: firstRect, font: letterFont, color: textColor)
            }

            let secondRect = NSRect(x: horizontalPadding + ringSize + ringGap, y: y, width: ringSize, height: ringSize)
            drawRing(in: secondRect, percent: second.percent, lineWidth: 2.1, monochrome: monochrome)
            if !second.ringBadge.isEmpty {
                drawCenteredText(second.ringBadge, in: secondRect, font: letterFont, color: textColor)
            }

            return true
        }
    }

    private static func renderNumbersOnly(
        first: RenderedSlot,
        second: RenderedSlot,
        monochrome: Bool
    ) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)
        let firstPrefix = first.textLabel.isEmpty ? "" : "\(first.textLabel) "
        let firstValue = first.percent.map { "\($0)%" } ?? "--"
        let secondPrefix = second.textLabel.isEmpty ? "" : "\(second.textLabel) "
        let secondValue = second.percent.map { "\($0)%" } ?? "--"

        let firstPrefixSize = firstPrefix.isEmpty ? .zero : measureText(firstPrefix, font: font)
        let firstValueSize = measureText(firstValue, font: font)
        let secondPrefixSize = secondPrefix.isEmpty ? .zero : measureText(secondPrefix, font: font)
        let secondValueSize = measureText(secondValue, font: font)

        let totalWidth = ceil(
            horizontalPadding * 2
            + firstPrefixSize.width + firstValueSize.width
            + itemGap
            + secondPrefixSize.width + secondValueSize.width
        )

        return NSImage(size: NSSize(width: totalWidth, height: barHeight), flipped: false) { _ in
            let labelColor = primaryTextColor(monochrome: monochrome)
            let firstColor = statusNSColor(for: first.percent, monochrome: monochrome)
            let secondColor = statusNSColor(for: second.percent, monochrome: monochrome)

            var x = horizontalPadding
            let y = (barHeight - firstValueSize.height) / 2.0

            if !firstPrefix.isEmpty {
                drawText(firstPrefix, at: NSPoint(x: x, y: y), font: font, color: labelColor)
                x += firstPrefixSize.width
            }

            drawText(firstValue, at: NSPoint(x: x, y: y), font: font, color: firstColor)
            x += firstValueSize.width + itemGap

            if !secondPrefix.isEmpty {
                drawText(secondPrefix, at: NSPoint(x: x, y: y), font: font, color: labelColor)
                x += secondPrefixSize.width
            }

            drawText(secondValue, at: NSPoint(x: x, y: y), font: font, color: secondColor)

            return true
        }
    }

    // MARK: - Drawing Primitives

    private static func drawRing(
        in ringRect: NSRect,
        percent: Int?,
        lineWidth: CGFloat,
        monochrome: Bool
    ) {
        let inset = lineWidth / 2.0
        let pathRect = ringRect.insetBy(dx: inset, dy: inset)
        let center = NSPoint(x: pathRect.midX, y: pathRect.midY)
        let radius = min(pathRect.width, pathRect.height) / 2.0

        let trackColor = monochrome
            ? NSColor.black.withAlphaComponent(0.25)
            : NSColor.labelColor.withAlphaComponent(0.20)
        let trackPath = NSBezierPath(ovalIn: pathRect)
        trackPath.lineWidth = lineWidth
        trackColor.setStroke()
        trackPath.stroke()

        guard let percent else { return }
        let fraction = min(max(Double(percent) / 100.0, 0.0), 1.0)
        guard fraction > 0.001 else { return }

        let strokeColor = statusNSColor(for: percent, monochrome: monochrome)
        strokeColor.setStroke()

        if fraction >= 0.999 {
            let fullPath = NSBezierPath(ovalIn: pathRect)
            fullPath.lineWidth = lineWidth
            fullPath.stroke()
        } else {
            let arcPath = NSBezierPath()
            arcPath.lineCapStyle = .round
            arcPath.lineWidth = lineWidth
            arcPath.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: 90,
                endAngle: 90 - CGFloat(fraction) * 360.0,
                clockwise: true
            )
            arcPath.stroke()
        }
    }

    private static func primaryTextColor(monochrome: Bool) -> NSColor {
        monochrome ? .black : .labelColor
    }

    private static func statusNSColor(for percent: Int?, monochrome: Bool) -> NSColor {
        if monochrome {
            return .black
        }
        guard let percent else {
            return .secondaryLabelColor
        }
        if percent >= 50 {
            return .systemGreen
        }
        if percent >= 20 {
            return .systemOrange
        }
        return .systemRed
    }

    private static func measureText(_ text: String, font: NSFont) -> NSSize {
        (text as NSString).size(withAttributes: [.font: font])
    }

    private static func drawText(_ text: String, at point: NSPoint, font: NSFont, color: NSColor) {
        (text as NSString).draw(
            at: point,
            withAttributes: [
                .font: font,
                .foregroundColor: color
            ]
        )
    }

    private static func drawCenteredText(_ text: String, in rect: NSRect, font: NSFont, color: NSColor) {
        let size = measureText(text, font: font)
        let point = NSPoint(
            x: rect.midX - size.width / 2.0,
            y: rect.midY - size.height / 2.0 - 0.5
        )
        drawText(text, at: point, font: font, color: color)
    }
}
