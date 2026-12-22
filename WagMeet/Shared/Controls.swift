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

/// The big button. `go` is the one thing to do next, so there is only ever one of them on a screen.
struct PillStyle: ButtonStyle {
    enum Kind { case go, quiet, danger }
    var kind = Kind.go
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.wagButton)
            .multilineTextAlignment(.center)
            .foregroundStyle(!isEnabled ? Tone.soft : kind == .go ? Tone.onBall : kind == .quiet ? Tone.ink : Tone.danger)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            // It only turns bright once it can be pressed.
            .background(kind == .go && isEnabled ? Tone.ball : Tone.sunk, in: .rect(cornerRadius: 28))
            .animation(.easeOut(duration: 0.2), value: isEnabled)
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
    /// For rows, which only give a little.
    static var row: PressStyle { PressStyle(scale: 0.985) }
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
                .font(.wagLabel)
                .foregroundStyle(isOn ? Tone.paper : Tone.ink)
                .padding(.horizontal, 15)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(isOn ? Tone.ink : Tone.sunk, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.press)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Pick one of a few. The marker slides to whichever you choose, the way Round's does.
struct Pick<Value: Hashable>: View {
    private struct Option: Identifiable {
        let id: Value
        let word: String
    }

    private let title: String
    private let options: [Option]
    @Binding private var choice: Value
    @Namespace private var marker
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ title: String, _ values: [Value], choice: Binding<Value>, word: (Value) -> String) {
        self.title = title
        options = values.map { Option(id: $0, word: word($0)) }
        _choice = choice
    }

    private func choose(_ id: Value) {
        guard choice != id else { return }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.32, bounce: 0.2)) { choice = id }
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                Wrap { ForEach(options) { option in Chip(title: option.word, isOn: option.id == choice) { choose(option.id) } } }
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 0) { ForEach(options) { part($0) } }
                    .padding(Space.xs)
                    .background(Tone.sunk, in: .capsule)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func part(_ option: Option) -> some View {
        let isOn = option.id == choice
        return Button {
            Haptics.shared.tick()
            choose(option.id)
        } label: {
            Text(option.word)
                .font(.wagLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(isOn ? Tone.ink : Tone.soft)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if isOn {
                        Capsule().fill(Tone.card).shadow(color: .black.opacity(0.12), radius: 3, y: 1).matchedGeometryEffect(id: "marker", in: marker)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Lays things in a row and wraps when they run out of room, whatever the text size.
struct Wrap: Layout {
    var spacing: CGFloat = Space.s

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

/// The face of a round glass button. The size and shape live inside the label, so the whole
/// circle answers a finger and not just the little picture in the middle.
struct RoundGlyph: View {
    let icon: String

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(Tone.ink)
            .frame(width: 44, height: 44)
            .glassEffect(.regular.interactive(), in: .circle)
            .contentShape(.circle)
    }
}

/// A small glass button that sits on a picture.
struct PictureButton: View {
    let title: String
    let icon: String
    /// A dot for something new behind it.
    var isNew = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.shared.tap()
            action()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 15, weight: .bold))
                Text(title).font(.wagLabel)
                if isNew { Circle().fill(Tone.ball).stroke(Tone.onBall, lineWidth: 1.5).frame(width: 10, height: 10).accessibilityLabel("Something new") }
            }
            .foregroundStyle(Tone.ink)
            .padding(.horizontal, 15)
            .frame(minHeight: 44)
            .glassEffect(.regular.interactive(), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.press)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

/// The one text box.
struct Field: View {
    let title: String
    let hint: String
    @Binding var text: String
    /// What is wrong, if anything is.
    var trouble: String?
    /// Opens the keyboard straight away, for sheets that only ask one thing.
    var focuses = false
    var submit: () -> Void = {}
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SmallTitle(title: title)
            TextField(hint, text: $text)
                .font(.display(22, .title3))
                .foregroundStyle(Tone.ink)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .onSubmit(submit)
                .padding(.horizontal, Space.l)
                .frame(minHeight: 56)
                .background(Tone.card, in: .rect(cornerRadius: Corner.small))
                .overlay { RoundedRectangle(cornerRadius: Corner.small).strokeBorder(isTyping ? Tone.ink : Tone.line, lineWidth: isTyping ? 2 : 1).allowsHitTesting(false) }
                .animation(.easeOut(duration: 0.15), value: isTyping)
                .accessibilityLabel(title)
                .onAppear { if focuses { isTyping = true } }
            if let trouble { Text(trouble).font(.wagSmall).foregroundStyle(Tone.danger) }
        }
    }
}

// MARK: Asking and undoing

/// Something worth checking before it happens.
struct Question: Identifiable {
    let id = UUID()
    let title: String
    let words: String
    let yes: String
    var no = "Keep it"
    let action: () -> Void
}

private struct Asking: View {
    let question: Question
    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 320

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.page) {
                Headline(title: question.title, words: question.words)
                VStack(spacing: Space.m) {
                    Button(question.yes, role: .destructive) {
                        dismiss()
                        question.action()
                    }
                    .buttonStyle(.pill(.danger))
                    Button(question.no) { dismiss() }.buttonStyle(.pill(.quiet))
                }
            }
            .padding(.horizontal, Space.page)
            .padding(.top, 36)
            .padding(.bottom, Space.l)
            .readable()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Tone.paper)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
    }
}

extension View {
    /// Asks from the bottom of the screen, in the app's own voice.
    func asks(_ question: Binding<Question?>) -> some View { sheet(item: question) { Asking(question: $0) } }
}

/// Something just happened that can be taken back for a few seconds.
struct Slip: Identifiable {
    let id = UUID()
    let words: String
    var undo: (() -> Void)?
}

struct SlipBar: View {
    @Binding var slip: Slip?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dogsHoldStill) private var holdStill

    var body: some View {
        ZStack {
            if let slip {
                HStack(spacing: Space.m) {
                    Text(slip.words).font(.wagStrong).foregroundStyle(Tone.paper).frame(maxWidth: .infinity, alignment: .leading)
                    if let undo = slip.undo {
                        Button("Undo") {
                            Haptics.shared.tap()
                            undo()
                            self.slip = nil
                        }
                        .font(.wagLabel)
                        .foregroundStyle(Tone.onBall)
                        .padding(.horizontal, 15)
                        .frame(minHeight: 44)
                        .background(Tone.ball, in: .capsule)
                        .buttonStyle(.press)
                    }
                }
                .padding(.leading, Space.l)
                .padding(.trailing, slip.undo == nil ? Space.l : 6)
                .padding(.vertical, 6)
                .frame(minHeight: 56)
                .background(Tone.ink, in: .rect(cornerRadius: 28))
                .readable(480)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .task(id: slip.id) {
                    AccessibilityNotification.Announcement(slip.words).post()
                    // Long enough to notice a slip, and longer still for anyone having it read out.
                    try? await Task.sleep(for: .seconds(holdStill ? 60 : UIAccessibility.isVoiceOverRunning ? 20 : 7))
                    guard !Task.isCancelled else { return }
                    self.slip = nil
                }
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.2), value: slip?.id)
    }
}
