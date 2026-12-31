import DogKit
import SwiftUI

/// Everyone you've met, looking over the fence.
struct PackView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var filter = Filter.everyone
    @State private var isAdding = false
    @State private var open: Friend.ID?
    @State private var width: CGFloat = 342
    @Namespace private var zoom
    var goSniff: () -> Void

    enum Filter: String, CaseIterable { case everyone = "Everyone", buddies = "Walk buddies", memory = "From memory" }

    /// Whoever is out first, then walk buddies, then everyone else, by name.
    private var friends: [Friend] {
        let out = Set((model.wag.atThePark(model.now) + model.wag.onTheirWay(model.now)).map(\.id))
        func rank(_ f: Friend) -> Int { out.contains(f.id) ? 0 : f.isWalkBuddy ? 1 : f.hasSniffed ? 2 : 3 }
        return model.wag.friends.filter {
            switch filter {
            case .everyone: true
            case .buddies: $0.isWalkBuddy
            case .memory: !$0.hasSniffed
            }
        }
        .sorted { (rank($0), $0.tag.name) < (rank($1), $1.tag.name) }
    }

    private var subtitle: String {
        let all = model.wag.friends.count, out = model.wag.atThePark(model.now).count
        guard all > 0 else { return "Every dog you meet goes here" }
        return all.of("dog") + (out > 0 ? ", \(out) out now" : "")
    }

    var body: some View {
        NavigationStack {
            TabPage(title: "The pack", subtitle: subtitle, width: 980) {
                add
            } content: {
                if model.wag.friends.isEmpty { empty } else {
                    Pick("Show", Filter.allCases, choice: $filter) { $0.rawValue }.frame(maxWidth: 560).frame(maxWidth: .infinity, alignment: .leading)
                    if friends.isEmpty {
                        Text(filter == .buddies ? "Walk buddies see each other's walks. Open a dog you've sniffed to make them one." : "Dogs you add from memory, whose people aren't on WagMeet, show up here.")
                            .font(.wagBody).foregroundStyle(Tone.soft)
                    } else { rows }
                }
            }
            .navigationDestination(item: $open) { id in
                TagView(id: id, goSniff: goSniff).navigationTransition(.zoom(sourceID: id, in: zoom))
            }
        }
        .sheet(isPresented: $isAdding) { RememberSheet() }
    }

    private var add: some View {
        Menu {
            Button("Sniff a dog", systemImage: "nose", action: goSniff)
            Button("Add one from memory", systemImage: "pencil") { isAdding = true }
        } label: { RoundGlyph(icon: "plus") }
            .accessibilityLabel("Add a dog")
    }

    private var rows: some View {
        // Bigger dogs where there is room for them.
        let widest: CGFloat = typeSize.isAccessibilitySize ? 170 : width > 640 ? 180 : 132
        let columns = max(typeSize.isAccessibilitySize ? 2 : 3, Int(width / widest))
        let chunks = stride(from: 0, to: friends.count, by: columns).map { Array(friends[$0..<min($0 + columns, friends.count)]) }
        return LazyVStack(spacing: Space.l) {
            ForEach(Array(chunks.enumerated()), id: \.offset) { index, chunk in
                FenceRow(friends: chunk, columns: columns, offset: index * columns, zoom: zoom) { open = $0 }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    @ViewBuilder private var empty: some View {
        Picture(colour: Tone.sky) {
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(["corgi", "pug", "poodle"], id: \.self) { id in
                        DogView(Breed.named(id).look, pose: .peeking, frozen: true).grayscale(1).opacity(0.35)
                    }
                }
                .padding(.horizontal, Space.page)
                .padding(.top, Space.page)
                .padding(.bottom, -30)
                .frame(maxHeight: .infinity, alignment: .bottom)
                HStack(spacing: Space.xs) { ForEach(0..<3, id: \.self) { _ in Board().frame(height: 62) } }.padding(.horizontal, -Space.s)
            }
            .accessibilityHidden(true)
        }
        Headline(title: "Who do you know?", words: "Meet a dog in person and sniff their tag, or add one from memory. Nobody can find you here, and you can't find strangers.")
        Button("Sniff a dog", action: goSniff).buttonStyle(.pill)
        Button("Add one from memory") { isAdding = true }.buttonStyle(.pill(.quiet))
    }
}

/// One plank of the fence, wide enough for a name.
struct Board: View {
    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: 12, topTrailingRadius: 12)
            .fill(Tone.fence)
            .stroke(Tone.line, lineWidth: 1)
    }
}

private struct FenceRow: View {
    let friends: [Friend]
    let columns: Int
    let offset: Int
    let zoom: Namespace.ID
    let pick: (Friend.ID) -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(alignment: .bottom, spacing: Space.xs) {
            ForEach(0..<columns, id: \.self) { i in
                // The fence carries on past the last dog.
                if i < friends.count { cell(friends[i], i) } else { label(friends[0]).hidden().background { Board() } }
            }
        }
        .padding(.horizontal, Space.m)
        .background(alignment: .bottom) { ends }
        .background(Tone.sky)
        .clipShape(.rect(cornerRadius: Corner.large))
    }

    /// Half a plank either side, so the fence runs off both edges.
    private var ends: some View {
        HStack {
            Board().frame(width: 30).offset(x: -22)
            Spacer()
            Board().frame(width: 30).offset(x: 22)
        }
        .frame(height: 58)
    }

    private func cell(_ friend: Friend, _ i: Int) -> some View {
        Button {
            Haptics.shared.tap()
            pick(friend.id)
        } label: {
            VStack(spacing: 0) {
                DogView(friend.tag, pose: .peeking, seed: offset + i)
                    .opacity(friend.hasSniffed ? 1 : 0.55)
                    .grayscale(friend.hasSniffed ? 0 : 0.85)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: 170)
                    .padding(.top, 22)
                    .padding(.bottom, -32)
                label(friend).background { Board() }
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressStyle(scale: 0.97))
        .matchedTransitionSource(id: friend.id, in: zoom)
        .accessibilityLabel("\(friend.tag.name), \(words(friend))")
    }

    private func label(_ friend: Friend) -> some View {
        VStack(spacing: 1) {
            Text(friend.tag.name).font(.wagName).tracking(-0.2).foregroundStyle(Tone.ink)
            HStack(spacing: 5) {
                if friend.incoming?.park != nil { Circle().fill(Tone.leaf).frame(width: 8, height: 8) }
                Text(words(friend)).font(.wagTiny).foregroundStyle(Tone.soft)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 6)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
    }

    /// Only ever what they chose to share. Never "at home", never "last seen".
    private func words(_ friend: Friend) -> String {
        if let walk = friend.incoming, walk.park != nil { return walk.hasStarted(model.now) ? "at the park" : "on the way" }
        if friend.isWalkBuddy { return "walk buddy" }
        return friend.hasSniffed ? "met" : "from memory"
    }
}
