import DogKit
import SwiftUI

/// Draw any dog in a few taps.
struct MakerView: View {
    @Binding var look: DogLook
    @Binding var breed: String
    var title = "Who's this?"
    var done = "That's my dog"
    var finish: () -> Void
    @State private var bounce = 0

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
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: -30))
            layout {
                stage
                    .frame(maxWidth: .infinity)
                    .frame(height: isWide ? nil : max(geo.size.height * 0.36, 190))
                    .background(Tone.blush.ignoresSafeArea())
                controls
                    .background(Tone.paper, in: .rect(topLeadingRadius: 32, topTrailingRadius: isWide ? 0 : 32))
                    .ignoresSafeArea(edges: .bottom)
                    .frame(maxWidth: isWide ? 460 : .infinity)
            }
        }
        .background(Tone.paper)
    }

    private var stage: some View {
        ZStack(alignment: .top) {
            HStack(alignment: .bottom, spacing: 0) {
                DogView(look, pose: .portrait, mood: .happy)
                DogView(look, seed: 3).padding(.bottom, 34)
            }
            .frame(maxWidth: 440)
            .padding(.top, 58)
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .phaseAnimator([1, 1.05, 1], trigger: bounce) { $0.scaleEffect($1, anchor: .bottom) } animation: { _ in .spring(duration: 0.25, bounce: 0.5) }
            Text(title)
                .font(.wagTitle).lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(Tone.onBright)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24).padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var controls: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Choices(title: "Start from") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Breed.all) { option in breedCard(option) }
                        }
                    }
                    .scrollClipDisabled()
                }
                picker("Ears", DogLook.Ears.allCases, \.ears) { $0.word }
                swatches("Coat", Self.coats, \.coat)
                picker("Markings", DogLook.Marking.allCases, \.marking) { $0.word }
                if ![.plain, .spots, .dusky].contains(look.marking) || look.tail == .plume { swatches("Markings colour", Self.lights, \.light) }
                picker("Shape", DogLook.Build.allCases, \.build) { $0.word }
                picker("Tail", DogLook.Tail.allCases, \.tail) { $0.word }
                picker("Fur", DogLook.Coat.allCases, \.fur) { $0 == .fluffy ? "Fluffy" : "Smooth" }
                picker("Eyes", [false, true], \.blueEyes) { $0 ? "Blue" : "Brown" }
                swatches("Collar", Self.collars, \.collar)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 12)
            .readable()
        }
        .safeAreaInset(edge: .bottom) {
            Button(done, action: finish).buttonStyle(.pill(.ink)).padding(.horizontal, 20).padding(.vertical, 12).readable()
                .background(Tone.paper)
        }
    }

    private func set<Value: Equatable>(_ path: WritableKeyPath<DogLook, Value>, _ value: Value) {
        guard look[keyPath: path] != value else { return }
        withAnimation(.snappy) { look[keyPath: path] = value }
        bounce += 1
    }

    private func breedCard(_ option: Breed) -> some View {
        Button {
            Haptics.shared.tap()
            breed = option.id
            withAnimation(.snappy) { look = option.look }
            bounce += 1
        } label: {
            VStack(spacing: 0) {
                DogView(option.look, pose: .peeking, frozen: true).frame(width: 66).padding(.top, 8)
                    .frame(height: 74, alignment: .top).clipped()
                Text(option.name).font(.wagSmall).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(Tone.ink).padding(.horizontal, 6).padding(.vertical, 7)
            }
            .frame(width: 98)
            .background(breed == option.id ? Tone.ball.opacity(0.45) : Tone.card)
            .clipShape(.rect(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(breed == option.id ? Tone.ink : Tone.line, lineWidth: 2) }
        }
        .buttonStyle(.press)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel(option.name)
        .accessibilityAddTraits(breed == option.id ? .isSelected : [])
    }

    private func picker<Value: Hashable>(_ title: String, _ options: [Value], _ path: WritableKeyPath<DogLook, Value>, word: @escaping (Value) -> String) -> some View {
        Choices(title: title) {
            Wrap { ForEach(options, id: \.self) { option in Chip(title: word(option), isOn: look[keyPath: path] == option) { set(path, option) } } }
        }
    }

    private func swatches(_ title: String, _ options: [(name: String, coat: RGB)], _ path: WritableKeyPath<DogLook, RGB>) -> some View {
        Choices(title: title) {
            Wrap(spacing: 10) {
                ForEach(options, id: \.name) { option in
                    let isOn = look[keyPath: path] == option.coat
                    Button {
                        Haptics.shared.tick()
                        set(path, option.coat)
                    } label: {
                        Circle().fill(Color(option.coat)).frame(width: 36, height: 36)
                            .overlay { Circle().strokeBorder(Tone.line, lineWidth: 1) }
                            .padding(5)
                            .overlay { Circle().strokeBorder(isOn ? Tone.ink : .clear, lineWidth: 3) }
                            .contentShape(.circle)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(option.name)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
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
