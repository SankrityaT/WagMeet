import DogKit
import SwiftUI

// The parts every screen is made of. A screen never sets its own margin, corner or background:
// it asks for a page, a picture, a card or a group of rows, and they all come out the same.

// MARK: Pages

/// The title at the top of each tab, in the same place on every one.
struct PageHeader<Trailing: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .top, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(title).font(.wagTitle).tracking(-0.7).lineLimit(2).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                if let subtitle { Text(subtitle).font(.wagBody).foregroundStyle(Tone.soft) }
            }
            .foregroundStyle(Tone.ink)
            Spacer(minLength: 0)
            trailing
        }
        .padding(.top, Space.page)
    }
}

/// One of the five tabs.
struct TabPage<Trailing: View, Content: View>: View {
    let title: String
    var subtitle: String?
    var width: CGFloat = 560
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                PageHeader(title: title, subtitle: subtitle) { trailing }
                content
            }
            .padding(.horizontal, Space.page)
            .padding(.bottom, Space.page)
            .readable(width)
        }
        .paper()
        // Never seen, but it's what the way back is called on the next page.
        .navigationTitle(title)
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension TabPage where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, width: CGFloat = 560, @ViewBuilder content: () -> Content) {
        self.init(title: title, subtitle: subtitle, width: width, trailing: { EmptyView() }, content: content)
    }
}

/// Everything that is pushed or slides up. The way out is always top left, and the way forward
/// is always at the bottom.
struct Page<Content: View, Footer: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) { content }
                .padding(.horizontal, Space.page)
                .padding(.top, Space.m)
                .padding(.bottom, Space.page)
                .readable()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .pageFooter { footer }
        .pageTitle(title)
    }
}

extension Page where Footer == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, content: content, footer: { EmptyView() })
    }
}

/// The big line and the sentence under it, on pages that say one thing.
struct Headline: View {
    let title: String
    var words: String?
    var above: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            if let above { Text(above).font(.wagSmall).foregroundStyle(Tone.soft) }
            Text(title).font(.wagBig).tracking(-0.6).minimumScaleFactor(0.6).foregroundStyle(Tone.ink).accessibilityAddTraits(.isHeader)
            if let words { Text(words).font(.wagBody).foregroundStyle(Tone.soft) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// The small title between the way out and whatever is on the right.
    func pageTitle(_ title: String) -> some View {
        background(Tone.paper)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .principal) { Text(title).font(.wagStrong).foregroundStyle(Tone.ink).accessibilityAddTraits(.isHeader) } }
    }

    /// Where the way forward lives.
    func pageFooter<Footer: View>(@ViewBuilder _ footer: () -> Footer) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            if Footer.self != EmptyView.self {
                VStack(spacing: Space.m) { footer() }
                    .padding(.horizontal, Space.page)
                    .padding(.vertical, Space.m)
                    .readable()
                    .background(Tone.paper.opacity(0.96), ignoresSafeAreaEdges: .bottom)
            }
        }
    }

    /// Keeps lines a comfortable length on wide screens, centred.
    func readable(_ width: CGFloat = 560) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }

    /// The one background, reaching up behind the clock so nothing scrolls through it.
    func paper() -> some View {
        background(Tone.paper)
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(Tone.paper, ignoresSafeAreaEdges: .top) }
    }

    /// For sheets and covers: a stack with a close button where the back button would be.
    func closable(_ close: @escaping () -> Void) -> some View {
        NavigationStack {
            toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark", action: close) } }
        }
    }

    func surface(_ corner: CGFloat = Corner.large) -> some View {
        background(Tone.card, in: .rect(cornerRadius: corner))
            .overlay { RoundedRectangle(cornerRadius: corner).strokeBorder(Tone.line, lineWidth: 1).allowsHitTesting(false) }
    }
}

// MARK: Pictures

extension EnvironmentValues {
    /// True on a wide screen, where the words go next to the picture and it can use the whole height.
    @Entry var isBesideWords = false
}

/// Every picture lives in one of these. Whatever colour it has stays inside.
struct Picture<Content: View>: View {
    /// `fill` takes whatever room it is given.
    enum Size { case short, medium, tall, fill }
    var size = Size.medium
    var colour = Tone.sunk
    @ViewBuilder var content: Content
    @Environment(\.isBesideWords) private var isBesideWords

    private func height(_ room: CGFloat) -> CGFloat {
        switch size {
        case .short: isBesideWords ? beside(room) : min(max(room * 0.24, 150), 220)
        case .medium: isBesideWords ? beside(room) : min(max(room * 0.35, 220), 420)
        case .tall: min(max(room * 0.48, 260), 480)
        case .fill: room
        }
    }
    private func beside(_ room: CGFloat) -> CGFloat { min(max(room * 0.56, 220), 720) }

    var body: some View {
        Group {
            if size == .fill {
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                content.frame(maxWidth: .infinity, maxHeight: .infinity).containerRelativeFrame(.vertical) { room, _ in height(room) }
            }
        }
        .background(colour)
        .clipShape(.rect(cornerRadius: Corner.large))
    }
}

/// A dog's portrait, standing on the bottom edge of its picture.
struct DogPortrait: View {
    let tag: DogTag
    var wearing: [Wear]?

    var body: some View {
        DogView(tag.look, pose: .portrait, mood: .happy, ribbon: tag.space == .needsSpace, wearing: wearing ?? tag.wearing)
            .padding(.top, 34)
            .padding(.bottom, -6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

/// Rings spreading out behind something worth looking at.
struct Rings: View {
    var colour = Tone.card
    var centre = UnitPoint.center
    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill

    var body: some View {
        let holds = lessMotion || holdStill
        TimelineView(.animation(minimumInterval: 1 / 30, paused: holds)) { context in
            Canvas { canvas, size in
                let t = holds ? 0.4 : context.date.timeIntervalSinceReferenceDate / 6
                let reach = max(size.width, size.height) * 0.8
                for i in 0..<4 {
                    let p = (t + Double(i) / 4).truncatingRemainder(dividingBy: 1), r = 24 + reach * p
                    let middle = CGPoint(x: size.width * centre.x, y: size.height * centre.y)
                    canvas.stroke(Path(ellipseIn: CGRect(x: middle.x - r, y: middle.y - r, width: r * 2, height: r * 2)),
                                  with: .color(colour.opacity(min(p * 6, 1) * (1 - p))), lineWidth: 24)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Cards and rows

struct Card<Content: View>: View {
    var spacing = Space.m
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.l)
            .surface()
    }
}

/// A card's title, with a small fact on the right.
struct CardTitle: View {
    let title: String
    var fact: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(title).font(.wagHeading).foregroundStyle(Tone.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let fact { Text(fact).font(.wagSmall).foregroundStyle(Tone.soft) }
        }
    }
}

/// Rows that belong together, in one card with a hairline between them.
struct Rows<Content: View>: View {
    /// Lines the hairline up with the words.
    var inset: CGFloat = 54
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    row
                    if row.id != rows.last?.id { Rectangle().fill(Tone.line).frame(height: 1).padding(.leading, inset) }
                }
            }
        }
        .padding(.vertical, Space.xs)
        .surface()
    }
}

/// The words over a group of rows or choices.
struct SmallTitle: View {
    let title: String
    var body: some View { Text(title).font(.wagLabel).foregroundStyle(Tone.soft).accessibilityAddTraits(.isHeader) }
}

struct Titled<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SmallTitle(title: title)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// An icon, a title and a line under it. Used on its own inside switches.
struct RowWords: View {
    var icon: String?
    let title: String
    var detail: String?
    var colour = Tone.ink

    var body: some View {
        HStack(spacing: 14) {
            if let icon { Image(systemName: icon).font(.system(size: 18, weight: .semibold)).frame(width: 24).foregroundStyle(colour).accessibilityHidden(true) }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.wagStrong).foregroundStyle(colour)
                if let detail { Text(detail).font(.wagSmall).foregroundStyle(Tone.soft) }
            }
            .multilineTextAlignment(.leading)
        }
    }
}

/// A row that goes somewhere.
struct LinkRow: View {
    var icon: String?
    let title: String
    var detail: String?
    var value: String?
    var colour = Tone.ink
    var goes = true

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s) { words; Spacer(minLength: Space.s); fact.lineLimit(1); arrow }
            HStack(spacing: Space.s) {
                VStack(alignment: .leading, spacing: 1) { words; fact.padding(.leading, icon == nil ? 0 : 38) }
                Spacer(minLength: 0)
                arrow
            }
        }
        .rowRoom()
    }

    private var words: some View { RowWords(icon: icon, title: title, detail: detail, colour: colour) }
    @ViewBuilder private var fact: some View { if let value { Text(value).font(.wagSmall).foregroundStyle(Tone.soft) } }
    @ViewBuilder private var arrow: some View {
        if goes { Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Tone.faint).accessibilityHidden(true) }
    }
}

extension View {
    /// The room every row takes up, whatever is in it.
    func rowRoom() -> some View {
        padding(.horizontal, Space.l)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(.rect)
    }
}

/// A dog's face in a circle, for lists.
struct DogFace: View {
    let tag: DogTag
    var size: CGFloat = 44

    var body: some View {
        DogView(tag, pose: .peeking, frozen: true)
            .frame(width: size * 0.92)
            .padding(.top, size * 0.1)
            .frame(width: size, height: size, alignment: .top)
            .background(Tone.sky)
            .clipShape(.circle)
    }
}

/// A number and what it counts.
struct Stat: View {
    let value: String
    let words: String
    var font = Font.wagStat

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(font).tracking(-0.3).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(Tone.ink)
            // One word never breaks in the middle, however big it gets.
            Text(words).font(.wagSmall).lineLimit(words.contains(" ") ? 2 : 1).minimumScaleFactor(0.6).foregroundStyle(Tone.soft)
        }
        // As tall as its neighbours.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.horizontal, 14)
        .padding(.vertical, Space.m)
        .surface(Corner.small)
        .accessibilityElement(children: .combine)
    }
}

/// How far along something is.
struct Bar: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            Capsule().fill(Tone.leaf).frame(width: max(geo.size.width * min(max(value, 0), 1), value > 0 ? 6 : 0))
        }
        .frame(height: 6)
        .background(Tone.sunk, in: .capsule)
        .accessibilityHidden(true)
    }
}

/// Which step you are on.
struct ProgressPills: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: Space.s) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i == current ? Tone.ink : Tone.track).frame(width: i == current ? 32 : 8, height: 6)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.4, bounce: 0.2), value: current)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(count)")
        .accessibilityAddTraits(.isStaticText)
    }
}
