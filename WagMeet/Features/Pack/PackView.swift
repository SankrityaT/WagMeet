import DogKit
import SwiftUI

/// Everyone you've met, looking over the fence.
struct PackView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isAdding = false
    @State private var open: Friend.ID?
    @Namespace private var zoom
    var goSniff: () -> Void

    private static let boards: [(sky: Color, fence: Color)] = [
        (Tone.sky, Color(RGB(0x1E6E4A))), (Tone.blush, Color(RGB(0xA93524))), (Tone.butter, Color(RGB(0x24508F))), (Tone.lilac, Color(RGB(0x5B3FA3))),
    ]

    /// Whoever is out first, then walk buddies, then everyone else, by name.
    private var friends: [Friend] {
        let out = Set((model.wag.atThePark(model.now) + model.wag.onTheirWay(model.now)).map(\.id))
        func rank(_ f: Friend) -> Int { out.contains(f.id) ? 0 : f.isWalkBuddy ? 1 : f.hasSniffed ? 2 : 3 }
        return model.wag.friends.sorted { (rank($0), $0.tag.name) < (rank($1), $1.tag.name) }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        if friends.isEmpty { empty } else { rows(width: geo.size.width) }
                    }
                    .padding(.bottom, 24)
                }
            }
            .background(Tone.paper)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $open) { id in
                TagView(id: id, goSniff: goSniff).navigationTransition(.zoom(sourceID: id, in: zoom))
            }
        }
        .sheet(isPresented: $isAdding) { RememberSheet() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(model.dogName)'s pack").font(.wagTitle).minimumScaleFactor(0.6).lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Text(friends.isEmpty ? "Every dog you meet goes here" : "\(friends.count) \(friends.count == 1 ? "dog" : "dogs")")
                    .font(.wagStrong).foregroundStyle(Tone.soft)
            }
            .foregroundStyle(Tone.ink)
            Spacer(minLength: 0)
            Menu("Add a dog", systemImage: "plus") {
                Button("Sniff a dog nearby", systemImage: "nose", action: goSniff)
                Button("Add one from memory", systemImage: "pencil") { isAdding = true }
            }
            .labelStyle(.iconOnly)
            .font(.system(size: 19, weight: .bold))
            .foregroundStyle(Tone.ink)
            .frame(width: 48, height: 48)
            .glassEffect(.regular.interactive(), in: .circle)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
    }

    private func rows(width: CGFloat) -> some View {
        let widest: CGFloat = typeSize.isAccessibilitySize ? 190 : 134
        let columns = max(typeSize.isAccessibilitySize ? 2 : 3, Int(width / widest))
        let chunks = stride(from: 0, to: friends.count, by: columns).map { Array(friends[$0..<min($0 + columns, friends.count)]) }
        return LazyVStack(spacing: 0) {
            ForEach(Array(chunks.enumerated()), id: \.offset) { index, chunk in
                let board = Self.boards[index % Self.boards.count]
                FenceRow(friends: chunk, columns: columns, sky: board.sky, fence: board.fence, offset: index * columns, zoom: zoom) { open = $0 }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 22) {
            ZStack(alignment: .bottom) {
                HStack(spacing: 6) {
                    ForEach(["corgi", "pug", "poodle"], id: \.self) { id in
                        DogView(Breed.named(id).look, pose: .peeking, frozen: true).grayscale(1).opacity(0.35)
                    }
                }
                .padding(.horizontal, 24)
                .offset(y: 26)
                Rectangle().fill(Self.boards[0].fence).frame(height: 54)
            }
            .frame(height: 200)
            .frame(maxWidth: .infinity)
            .background(Tone.sky)
            .clipped()
            .accessibilityHidden(true)
            VStack(spacing: 10) {
                Button("Sniff a dog", action: goSniff).buttonStyle(.pill)
                Button("Add one from memory") { isAdding = true }.buttonStyle(.pill(.quiet))
            }
            .padding(.horizontal, 22)
            .readable()
        }
    }
}

private struct FenceRow: View {
    let friends: [Friend]
    let columns: Int
    let sky: Color
    let fence: Color
    let offset: Int
    let zoom: Namespace.ID
    let pick: (Friend.ID) -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<columns, id: \.self) { i in
                // The fence carries on past the last dog.
                if i < friends.count { cell(friends[i], i) } else { label(friends[0]).hidden().background { Planks(colour: fence) } }
            }
        }
        .padding(.horizontal, 10)
        .background(alignment: .bottom) { sky }
    }

    private func cell(_ friend: Friend, _ i: Int) -> some View {
        Button {
            Haptics.shared.tap()
            pick(friend.id)
        } label: {
            VStack(spacing: 0) {
                DogView(friend.tag.look, pose: .peeking, seed: offset + i)
                    .opacity(friend.hasSniffed ? 1 : 0.55)
                    .grayscale(friend.hasSniffed ? 0 : 0.8)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: 150)
                    .padding(.top, 14 + CGFloat((offset + i) % 3) * 6)
                    .padding(.bottom, -34)
                label(friend).background { Planks(colour: fence) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressStyle(scale: 0.97))
        .matchedTransitionSource(id: friend.id, in: zoom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(friend.tag.name), \(words(friend))")
        .accessibilityAddTraits(.isButton)
    }

    private func label(_ friend: Friend) -> some View {
        VStack(spacing: 3) {
            Text(friend.tag.name).font(.wagName).lineLimit(1).minimumScaleFactor(0.6)
            status(friend)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
    }

    private func status(_ friend: Friend) -> some View {
        HStack(spacing: 5) {
            if friend.incoming?.park != nil { Circle().fill(Tone.ball).frame(width: 8, height: 8) }
            Text(words(friend)).font(.wagSmall).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    /// Only ever what they chose to share. Never "at home", never "last seen".
    private func words(_ friend: Friend) -> String {
        if let walk = friend.incoming, walk.park != nil { return walk.hasStarted(model.now) ? "at the park" : "on the way" }
        if friend.isWalkBuddy { return "walk buddy" }
        return friend.hasSniffed ? "met" : "from memory"
    }
}

private struct Planks: View {
    let colour: Color

    var body: some View {
        // The fence runs on past the row's edges, so neighbours join up.
        Canvas { canvas, size in
            canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(colour))
            var gaps = Path()
            for x in stride(from: 19.5, to: size.width, by: 39) { gaps.addRect(CGRect(x: x, y: 0, width: 2.5, height: size.height)) }
            canvas.fill(gaps, with: .color(.black.opacity(0.14)))
        }
        .padding(.horizontal, -10)
    }
}
