import DogKit
import SwiftUI

/// How everything answers a finger: quick down, slightly springy back.
struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.95
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.09) : .spring(duration: 0.3, bounce: 0.4), value: configuration.isPressed)
    }
}

/// The big button.
struct PillStyle: ButtonStyle {
    enum Kind { case ball, ink, quiet, danger }
    var kind = Kind.ball
    @Environment(\.isEnabled) private var isEnabled

    private var fill: Color {
        switch kind {
        case .ball: Tone.ball
        case .ink: Tone.ink
        case .quiet: Tone.quiet
        case .danger: Tone.danger
        }
    }
    private var text: Color {
        switch kind {
        case .ball: Tone.onBright
        case .ink, .danger: Tone.paper
        case .quiet: Tone.ink
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.wagButton)
            .multilineTextAlignment(.center)
            .foregroundStyle(text)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: .rect(cornerRadius: 28))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .animation(configuration.isPressed ? .easeOut(duration: 0.09) : .spring(duration: 0.3, bounce: 0.4), value: configuration.isPressed)
            .contentShape(.rect(cornerRadius: 28))
    }
}

extension ButtonStyle where Self == PillStyle {
    static var pill: PillStyle { PillStyle() }
    static func pill(_ kind: PillStyle.Kind) -> PillStyle { PillStyle(kind: kind) }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
}

/// A choice that is on or off.
struct Chip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.shared.tick()
            action()
        } label: {
            Text(title)
                .font(.wagSmall)
                .foregroundStyle(isOn ? Tone.paper : Tone.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(isOn ? Tone.ink : .clear, in: .capsule)
                .overlay { Capsule().strokeBorder(isOn ? Tone.ink : Tone.line, lineWidth: 2) }
                .contentShape(.capsule)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Lays things in a row and wraps when they run out of room, whatever the text size.
struct Wrap: Layout {
    var spacing: CGFloat = 8

    private func rows(_ views: Subviews, _ width: CGFloat) -> [(range: Range<Int>, height: CGFloat)] {
        var rows: [(Range<Int>, CGFloat)] = []
        var start = 0, x: CGFloat = 0, height: CGFloat = 0
        for (i, view) in views.enumerated() {
            let size = view.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + size.width > width {
                rows.append((start..<i, height))
                start = i; x = 0; height = 0
            }
            x += size.width + spacing
            height = max(height, size.height)
        }
        if start < views.count { rows.append((start..<views.count, height)) }
        return rows
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = rows(subviews, width)
        let tall = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let wide = rows.map { row in
            row.range.map { subviews[$0].sizeThatFits(ProposedViewSize(width: width, height: nil)).width }.reduce(0, +) + spacing * CGFloat(row.range.count - 1)
        }.max() ?? 0
        return CGSize(width: min(wide, width), height: tall)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(subviews, bounds.width) {
            var x = bounds.minX
            for i in row.range {
                let size = subviews[i].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
                subviews[i].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }
}

/// A titled group of choices.
struct Choices<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.wagSmall)
                .foregroundStyle(Tone.soft)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The face of a round glass button. The size and shape live inside the label, so the whole
/// circle answers a finger and not just the little picture in the middle.
struct RoundGlyph: View {
    let icon: String
    var size: CGFloat = 46

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(Tone.ink)
            .frame(width: size, height: size)
            .glassEffect(.regular.interactive(), in: .circle)
            .contentShape(.circle)
    }
}

struct RoundButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { RoundGlyph(icon: icon) }
            .buttonStyle(.press)
            .accessibilityLabel(title)
    }
}

extension View {
    /// Keeps lines a comfortable length on wide screens, centred.
    func readable(_ width: CGFloat = 560) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}
