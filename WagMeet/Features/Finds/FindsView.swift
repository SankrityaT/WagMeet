import DogKit
import SwiftUI

/// Everything your dog has brought home, and the shapes of what's still out there.
struct FindsView: View {
    @Environment(AppModel.self) private var model
    @State private var open: Find?

    /// Whatever you can only find right now goes first.
    private var sets: [FindSet] {
        let evening = Sky(model.now) == .dusk || Sky(model.now) == .night, winter = Season(model.now) == .winter
        func isSpecial(_ set: FindSet) -> Bool { set.when != .any && set.isOut(evening: evening, winter: winter) }
        return Finds.sets.filter(isSpecial) + Finds.sets.filter { !isSpecial($0) }
    }

    private var subtitle: String {
        let count = model.wag.found.count
        return count == 0 ? "\(model.dogName) brings something home from every good walk" : "\(model.dogName) has brought home \(count) of \(Finds.all.count)"
    }

    var body: some View {
        TabPage(title: "Finds", subtitle: subtitle, width: 980) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 310), spacing: Space.l, alignment: .top)], spacing: Space.l) {
                ForEach(sets) { set in card(set) }
            }
        }
        .sheet(item: $open) { FindCard(find: $0) }
    }

    private func card(_ set: FindSet) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                CardTitle(title: set.name, fact: "\(model.wag.has(set)) of \(set.finds.count)")
                Text(set.words).font(.wagSmall).foregroundStyle(Tone.soft)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s), count: 3), spacing: Space.s) {
                ForEach(set.finds) { find in
                    Button {
                        Haptics.shared.tap()
                        open = find
                    } label: { FindTile(find: find, found: model.wag.found[find.id]) }
                        .buttonStyle(.press)
                }
            }
        }
    }
}

struct FindTile: View {
    let find: Find
    let found: Found?

    var body: some View {
        FindView(find.id, isGhost: found == nil)
            .padding(14)
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .background(Tone.sunk, in: .rect(cornerRadius: Corner.small))
            .overlay(alignment: .topTrailing) {
                if let found, found.count > 1 { Text("\(found.count)\u{00D7}").font(.wagTiny).foregroundStyle(Tone.soft).padding(Space.s) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(found.map { "\(find.name)\($0.count > 1 ? ", \($0.count) times" : "")" } ?? "Not found yet")
    }
}

/// One thing, up close.
struct FindCard: View {
    let find: Find
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let found = model.wag.found[find.id], set = Finds.set(of: find.id)
        Page(title: set?.name ?? "") {
            Picture(size: .tall) {
                ZStack {
                    if found != nil { Rings() }
                    FindView(find.id, isGhost: found == nil).padding(34)
                }
            }
            if let found {
                Headline(title: find.name, words: find.words)
                Rows {
                    LinkRow(icon: "calendar", title: "First found", detail: "\(found.firstOn.dayWord(model.now).asOpening) at \(found.firstAt)", goes: false)
                    LinkRow(icon: "basket.fill", title: "Brought home", value: found.count == 1 ? "Once" : found.count == 2 ? "Twice" : "\(found.count) times", goes: false)
                    if find.isRare { LinkRow(icon: "sparkles", title: "A rare one", detail: "Most dogs never find this", goes: false) }
                }
            } else {
                Headline(title: find.isRare ? "Something rare" : "Not yet", words: set?.hint)
            }
        }
        .toolbar { if found != nil { ToolbarItem(placement: .topBarTrailing) { ShareFind(find: find) } } }
        .closable { dismiss() }
    }
}

/// Home from a walk. Your dog trots in with something, and drops it at your feet.
struct BroughtView: View {
    let find: Find
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var lessMotion
    @Environment(\.dogsHoldStill) private var holdStill
    @State private var stage = Stage.away
    /// The walk it came from, so you can note who was there while you still remember.
    @State private var walk: Walk.ID?

    private enum Stage: Int { case away, trotting, dropped }
    private var isStill: Bool { lessMotion || holdStill }
    private var set: FindSet? { Finds.set(of: find.id) }

    var body: some View {
        Page(title: "") {
            Picture(size: .tall) { scene }
            VStack(alignment: .leading, spacing: Space.l) {
                Headline(title: find.name, words: find.words, above: "\(model.dogName) brought you \(find.isRare ? "something rare" : "something")")
                if let set {
                    Card { CardTitle(title: set.name, fact: "\(model.wag.has(set)) of \(set.finds.count)"); Bar(value: Double(model.wag.has(set)) / Double(set.finds.count)) }
                }
                if let walk = model.wag.walks.first(where: { $0.id == walk }), !model.wag.friends.isEmpty {
                    Titled(title: "Who came along?") { Company(walk: walk) }
                }
            }
            .opacity(stage == .dropped ? 1 : 0)
        } footer: {
            Button("Put it with the others") { dismiss() }.buttonStyle(.pill).opacity(stage == .dropped ? 1 : 0)
        }
        .toolbar { if stage == .dropped { ToolbarItem(placement: .topBarTrailing) { ShareFind(find: find) } } }
        .closable { dismiss() }
        .task { await arrive() }
        .onDisappear { model.change { $0.pickUp(find.id) } }
    }

    private var scene: some View {
        GeometryReader { geo in
            let size = geo.size
            let dog = min(size.width * 0.62, size.height * 0.62, 320), floor = size.height * 0.88
            let look = model.wag.dog?.look ?? Breed.all[0].look
            let home = CGPoint(x: size.width * 0.36, y: floor - dog * 0.352)
            let at = CGPoint(x: stage == .away ? -dog * 0.7 : home.x, y: home.y)
            let mouth = DogView.mouth(of: look, gaze: CGPoint(x: 9, y: 0))
            let small = dog * 0.24, big = dog * 0.46
            let held = CGPoint(x: at.x + dog * (mouth.x - 0.5), y: at.y + dog * 0.8 * (mouth.y - 0.5) + small * 0.2)
            let down = CGPoint(x: min(size.width * 0.8, size.width - big * 0.56), y: floor - big * 0.42)
            ZStack {
                Rings(centre: UnitPoint(x: 0.62, y: 0.6)).opacity(stage == .dropped ? 1 : 0)
                if let tag = model.wag.dog {
                    DogView(tag, mood: stage == .dropped ? .happy : .open, gaze: CGPoint(x: 9, y: stage == .dropped ? 4 : 0), trots: stage == .trotting && !isStill)
                        .frame(width: dog)
                        .position(at)
                }
                // Kept at full size and scaled, so it stays sharp and grows as it falls.
                FindView(find.id)
                    .frame(width: big, height: big)
                    .scaleEffect(stage == .dropped ? 1 : small / big)
                    .rotationEffect(.degrees(stage == .dropped ? 0 : -14))
                    .position(stage == .dropped ? down : held)
            }
            .accessibilityHidden(true)
        }
    }

    private func arrive() async {
        walk = model.wag.walks.first { $0.finds.contains(find.id) }?.id
        guard !isStill else { stage = .dropped; Haptics.shared.drop(); return }
        try? await Task.sleep(for: .seconds(0.35))
        withAnimation(.easeOut(duration: 1.15)) { stage = .trotting }
        try? await Task.sleep(for: .seconds(1.3))
        Haptics.shared.drop()
        withAnimation(.spring(duration: 0.75, bounce: 0.5)) { stage = .dropped }
    }
}

/// Tap whoever came. It goes in your own diary and nowhere else.
struct Company: View {
    let walk: Walk
    @Environment(AppModel.self) private var model

    var body: some View {
        Wrap {
            ForEach(model.wag.friends) { friend in
                Chip(title: friend.tag.name, isOn: walk.friends.contains(friend.id)) { model.change { $0.toggle(friend.id, on: walk.id) } }
            }
        }
    }
}
