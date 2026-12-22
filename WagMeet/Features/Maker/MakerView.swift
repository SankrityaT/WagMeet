import DogKit
import SwiftUI

/// Draw any dog in a few taps. The dog stays put while you change it.
struct MakerView: View {
    @Binding var look: DogLook
    @Binding var breed: String
    var title = ""
    /// The big line, when this is a step on the way to somewhere.
    var headline: String?
    var step: Int?
    var done = "That's my dog"
    var finish: () -> Void
    @State private var part = Part.breed
    @State private var bounce = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    enum Part: String, CaseIterable { case breed = "Breed", face = "Face", coat = "Coat", shape = "Shape" }

    static let coats: [(name: String, coat: RGB)] = [
        ("Slate", RGB(0x6F8294)), ("Ginger", RGB(0xE8954A)), ("Sand", RGB(0xE3BE84)), ("Chestnut", RGB(0x8A5A3C)),
        ("Cocoa", RGB(0x4A332D)), ("Charcoal", RGB(0x34363A)), ("Cream", RGB(0xF6F2E8)), ("Red", RGB(0xB4552D)),
    ]
    static let lights: [(name: String, coat: RGB)] = [("White", RGB(0xFFF9EE)), ("Cream", RGB(0xF6D9A2)), ("Tan", RGB(0xC9793F)), ("Grey", RGB(0xB9C0C4))]
    static let collars: [(name: String, coat: RGB)] = [
        ("Red", RGB(0xF2553D)), ("Blue", RGB(0x2F6BDB)), ("Green", RGB(0x1E8C5A)), ("Yellow", RGB(0xF0C62E)),
        ("Pink", RGB(0xE86FA0)), ("Teal", RGB(0x167A8B)), ("Purple", RGB(0x7B5BD6)),
    ]

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > geo.size.height && geo.size.width > 640
            Group {
                if typeSize.isAccessibilitySize, !isWide {
                    // Big words need the whole height, so everything scrolls together.
                    ScrollView {
                        VStack(alignment: .leading, spacing: Space.l) { top; stage.frame(height: 200); parts; choices }.padding(.bottom, Space.l)
                    }
                } else if isWide {
                    HStack(alignment: .top, spacing: Space.page) {
                        VStack(alignment: .leading, spacing: Space.l) { top; stage }
                        VStack(alignment: .leading, spacing: Space.l) { parts; scroller }
                    }
                } else {
                    VStack(alignment: .leading, spacing: Space.l) { top; stage.frame(height: min(max(geo.size.height * 0.3, 140), 300)); parts; scroller }
                }
            }
            .padding(.horizontal, Space.page)
            .padding(.top, Space.m)
            .readable(isWide ? 980 : 560)
        }
        .pageFooter {
            if let step { ProgressPills(count: OnboardingView.Step.allCases.count, current: step) }
            Button(done, action: finish).buttonStyle(.pill)
        }
        .pageTitle(title)
    }

    @ViewBuilder private var top: some View { if let headline { Headline(title: headline) } }
    private var parts: some View { Pick("What to change", Part.allCases, choice: $part) { $0.rawValue } }
    private var scroller: some View { ScrollView { choices.padding(.bottom, Space.l) }.scrollBounceBehavior(.basedOnSize) }

    private var stage: some View {
        Picture(size: .fill) {
            HStack(alignment: .bottom, spacing: 0) {
                DogView(look, pose: .portrait, mood: .happy).padding(.bottom, -6)
                DogView(look, seed: 3).padding(.bottom, 12)
            }
            .frame(maxWidth: 440)
            .padding(.top, Space.page)
            .padding(.horizontal, Space.m)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .phaseAnimator([1, 1.05, 1], trigger: bounce) { $0.scaleEffect($1, anchor: .bottom) } animation: { _ in .spring(duration: 0.25, bounce: 0.5) }
        }
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch part {
            case .breed:
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 140 : 98), spacing: Space.s)], spacing: Space.s) {
                    ForEach(Breed.all) { option in breedCard(option) }
                }
                swatches("Collar", Self.collars, \.collar)
            case .face:
                picker("Ears", DogLook.Ears.allCases, \.ears) { $0.word }
                picker("Markings", DogLook.Marking.allCases, \.marking) { $0.word }
                picker("Eyes", [false, true], \.blueEyes) { $0 ? "Blue" : "Brown" }
            case .coat:
                swatches("Colour", Self.coats, \.coat)
                if ![.plain, .spots, .dusky].contains(look.marking) || look.tail == .plume { swatches("Markings colour", Self.lights, \.light) }
                picker("Fur", DogLook.Coat.allCases, \.fur) { $0 == .fluffy ? "Fluffy" : "Smooth" }
            case .shape:
                picker("Build", DogLook.Build.allCases, \.build) { $0.word }
                picker("Tail", DogLook.Tail.allCases, \.tail) { $0.word }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func set<Value: Equatable>(_ path: WritableKeyPath<DogLook, Value>, _ value: Value) {
        guard look[keyPath: path] != value else { return }
        withAnimation(.snappy) { look[keyPath: path] = value }
        bounce += 1
    }

    private func breedCard(_ option: Breed) -> some View {
        let isOn = breed == option.id
        return Button {
            Haptics.shared.tap()
            breed = option.id
            withAnimation(.snappy) { look = option.look }
            bounce += 1
        } label: {
            VStack(spacing: 0) {
                DogView(option.look, pose: .peeking, frozen: true).frame(width: 66).padding(.top, 10)
                    .frame(height: 74, alignment: .top).clipped()
                Text(option.name).font(.wagTiny).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
                    .foregroundStyle(Tone.ink).padding(.horizontal, 6).padding(.vertical, 7)
            }
            .frame(maxWidth: .infinity)
            .background(Tone.sunk)
            .clipShape(.rect(cornerRadius: Corner.small))
            .overlay { if isOn { RoundedRectangle(cornerRadius: Corner.small).strokeBorder(Tone.ink, lineWidth: 2.5) } }
        }
        .buttonStyle(.press)
        .accessibilityLabel(option.name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func picker<Value: Hashable>(_ title: String, _ options: [Value], _ path: WritableKeyPath<DogLook, Value>, word: @escaping (Value) -> String) -> some View {
        Titled(title: title) {
            Wrap { ForEach(options, id: \.self) { option in Chip(title: word(option), isOn: look[keyPath: path] == option) { set(path, option) } } }
        }
    }

    private func swatches(_ title: String, _ options: [(name: String, coat: RGB)], _ path: WritableKeyPath<DogLook, RGB>) -> some View {
        Titled(title: title) {
            Wrap { ForEach(options, id: \.name) { option in Swatch(name: option.name, colour: option.coat, isOn: look[keyPath: path] == option.coat) { set(path, option.coat) } } }
        }
    }
}

extension DogLook.Ears {
    var word: String {
        switch self {
        case .pointy: "Pointy"
        case .big: "Huge"
        case .floppy: "Floppy"
        case .long: "Long"
        case .folded: "Folded"
        case .curly: "Curly"
        case .tufted: "Tufted"
        }
    }
}

extension DogLook.Marking {
    var word: String {
        switch self {
        case .plain: "Plain"
        case .blaze: "Blaze"
        case .mask: "Mask"
        case .spots: "Spots"
        case .tan: "Eyebrows"
        case .cream: "Cheeks"
        case .muzzle: "Pale nose"
        case .dusky: "Dark nose"
        }
    }
}

extension DogLook.Build {
    var word: String {
        switch self {
        case .low: "Low rider"
        case .compact: "Compact"
        case .medium: "Medium"
        case .tall: "Leggy"
        }
    }
}

extension DogLook.Tail {
    var word: String {
        switch self {
        case .curl: "Curly"
        case .plume: "Feathery"
        case .whip: "Whippy"
        case .nub: "Nub"
        case .pom: "Pom pom"
        }
    }
}
