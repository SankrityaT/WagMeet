import CoreTransferable
import DogKit
import SwiftUI
import UniformTypeIdentifiers

/// The closet. Everything in it was earned on a walk, and nothing is for sale.
struct DressUpView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var slot = Wear.Slot.head
    @State private var wearing: [Wear] = []
    @State private var bounce = 0
    /// The one you last touched, so its terms can be read out below.
    @State private var looking: Wear?
    /// What was new when the door opened, so the dots don't vanish under your nose.
    @State private var fresh: Set<Wear> = []

    var body: some View {
        Page(title: "Dress up") {
            Picture {
                if let dog = model.wag.dog {
                    DogPortrait(tag: dog, wearing: wearing)
                        .phaseAnimator([1, 1.04, 1], trigger: bounce) { $0.scaleEffect($1, anchor: .bottom) } animation: { _ in .spring(duration: 0.25, bounce: 0.5) }
                }
            }
            Pick("Where it goes", Wear.Slot.allCases, choice: $slot) { $0.word }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Space.s, alignment: .top)], spacing: Space.m) {
                ForEach(Wear.allCases.filter { $0.slot == slot }) { wear in tile(wear) }
            }
            Text(terms).font(.wagSmall).foregroundStyle(Tone.soft).frame(maxWidth: .infinity).multilineTextAlignment(.center)
        } footer: {
            Button("Wear it") {
                Haptics.shared.jingle()
                model.change { $0.wear(wearing) }
                dismiss()
            }
            .buttonStyle(.pill)
            .disabled(wearing == model.wag.dog?.wearing)
        }
        .closable { dismiss() }
        .onAppear {
            wearing = model.wag.dog?.wearing ?? []
            fresh = model.wag.newInCloset
            if let first = Wear.allCases.first(where: fresh.contains) { slot = first.slot }
            model.change { $0.openCloset() }
        }
    }

    private var terms: String {
        guard let looking, looking.slot == slot else { return "Walk, meet dogs and finish sets to earn more." }
        if model.wag.closet.contains(looking) { return looking.name }
        return "\(looking.name). \(looking.terms(model.wag.progress(looking)))"
    }

    private func tile(_ wear: Wear) -> some View {
        let isEarned = model.wag.closet.contains(wear), isOn = wearing.contains(wear)
        return Button {
            looking = wear
            guard isEarned else { return Haptics.shared.no() }
            Haptics.shared.tap()
            bounce += 1
            if isOn { wearing.removeAll { $0 == wear } } else { wearing = wearing.filter { $0.slot != wear.slot } + [wear] }
        } label: {
            VStack(spacing: 5) {
                WearView(wear, isGhost: !isEarned)
                    .padding(Space.s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(Tone.sunk, in: .rect(cornerRadius: Corner.small))
                    .overlay { if isOn { RoundedRectangle(cornerRadius: Corner.small).strokeBorder(Tone.ink, lineWidth: 2.5) } }
                    .overlay(alignment: .topTrailing) {
                        if !isEarned { Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Tone.soft).padding(9) }
                        else if fresh.contains(wear) { Circle().fill(Tone.ball).stroke(Tone.onBall, lineWidth: 1.5).frame(width: 11, height: 11).padding(9) }
                    }
                Text(wear.name).font(.wagTiny).foregroundStyle(isEarned ? Tone.ink : Tone.soft).lineLimit(2).multilineTextAlignment(.center)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isEarned ? wear.name : "\(wear.name), locked. \(wear.terms(model.wag.progress(wear)))")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

/// A card to send to anyone. It is only the drawing: no tag to scan, no park, nothing about you.
struct ShareDogView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var words = "Walkies?"
    @State private var colour = Self.colours[0].colour
    @State private var picture: UIImage?
    @State private var card: DogCard?

    private static let colours: [(name: String, colour: RGB)] = [("Ball yellow", RGB(0xDDF03F)), ("Sky", RGB(0xAEE1EE)), ("Blush", RGB(0xFFC9B8)), ("Lilac", RGB(0xDCCBF2)), ("Paper", RGB(0xF6F7F0))]
    private static let sayings = ["Walkies?", "On my way", "Good dog", "Snow day", "Best friends", "Thank you!"]

    var body: some View {
        Page(title: "Share \(model.dogName)") {
            Picture(size: .tall) {
                if let dog = model.wag.dog {
                    CardArt(tag: dog, words: words, colour: colour)
                        .frame(width: 300, height: 380)
                        .clipShape(.rect(cornerRadius: 30))
                        .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
                        .fitted(300, 380)
                        .padding(Space.l)
                }
            }
            Titled(title: "Say") { Wrap { ForEach(Self.sayings, id: \.self) { saying in Chip(title: saying, isOn: words == saying) { words = saying } } } }
            Titled(title: "Card") {
                Wrap { ForEach(Self.colours, id: \.name) { option in
                    Swatch(name: option.name, colour: option.colour, isOn: colour == option.colour) { colour = option.colour }
                } }
            }
            Text("It's only the drawing. There's no tag to scan, no park, and nothing about you.").font(.wagSmall).foregroundStyle(Tone.soft)
        } footer: {
            if let card, let picture {
                ShareLink(item: card, preview: SharePreview("\(model.dogName) says \(words)", image: Image(uiImage: picture))) { Text("Share") }.buttonStyle(.pill)
            } else {
                Button("Share") {}.buttonStyle(.pill).disabled(true)
            }
        }
        .closable { dismiss() }
        .task(id: words + "\(colour.hex)") { draw() }
    }

    private func draw() {
        guard let dog = model.wag.dog else { return }
        let renderer = ImageRenderer(content: CardArt(tag: dog, words: words, colour: colour).frame(width: 300, height: 380))
        renderer.scale = 4
        picture = renderer.uiImage
        card = picture?.pngData().map(DogCard.init)
    }
}

nonisolated struct DogCard: Transferable {
    let png: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.png }.suggestedFileName("My dog.png")
    }
}

private struct CardArt: View {
    let tag: DogTag
    let words: String
    let colour: RGB

    var body: some View {
        ZStack {
            Color(colour)
            DogView(tag.look, pose: .portrait, mood: .happy, ribbon: tag.space == .needsSpace, wearing: tag.wearing, frozen: true)
                .frame(width: 236)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(y: 8)
            Text(words)
                .font(.custom("BagelFatOne-Regular", fixedSize: 40)).lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(Tone.onBall)
                .padding(.horizontal, 20)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 22)
        }
        .clipped()
    }
}

private extension View {
    /// Shrinks something of a known size to fit whatever room there is, keeping its shape.
    func fitted(_ width: CGFloat, _ height: CGFloat) -> some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / width, geo.size.height / height)
            self.scaleEffect(scale).frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// A round of colour to pick.
struct Swatch: View {
    let name: String
    let colour: RGB
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.shared.tick()
            action()
        } label: {
            Circle().fill(Color(colour)).frame(width: 34, height: 34)
                .overlay { Circle().strokeBorder(Tone.line, lineWidth: 1) }
                .padding(5)
                .overlay { Circle().strokeBorder(isOn ? Tone.ink : .clear, lineWidth: 2.5) }
                .contentShape(.circle)
        }
        .buttonStyle(.press)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
