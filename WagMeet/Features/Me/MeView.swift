import DogKit
import SwiftUI

/// Your dog's own page, and the useful things for a walk.
struct MeView: View {
    @Environment(AppModel.self) private var model
    @State private var isDrawing = false
    @State private var isEditing = false

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let isWide = geo.size.width > 700
                ScrollView {
                    if let dog = model.wag.dog {
                        let layout = isWide ? AnyLayout(HStackLayout(alignment: .top, spacing: 24)) : AnyLayout(VStackLayout(spacing: 22))
                        layout {
                            hero(dog, height: isWide ? 420 : min(max(geo.size.height * 0.42, 260), 400)).frame(maxWidth: isWide ? 440 : .infinity)
                            VStack(spacing: 12) {
                                facts(dog)
                                NavigationLink { DiaryView() } label: { LinkRow(icon: "book.closed", title: "Walk diary", detail: diary) }
                                NavigationLink { PawCheckView() } label: { LinkRow(icon: "sun.max", title: "Paw check", detail: "Is the ground too hot?") }
                                NavigationLink { FirstHelloView() } label: { LinkRow(icon: "hands.clap", title: "First hellos", detail: "How to introduce two dogs") }
                                NavigationLink { SafetyView() } label: { LinkRow(icon: "hand.raised", title: "Safety", detail: model.wag.isQuiet ? "You're quiet" : "Who sees what, and delete everything") }
                            }
                            .buttonStyle(.press)
                            .padding(.horizontal, isWide ? 0 : 20)
                        }
                        .padding(isWide ? 24 : 0)
                        .padding(.bottom, 24)
                    }
                }
                .ignoresSafeArea(edges: isWide ? [] : .top)
            }
            .background(Tone.paper)
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(isPresented: $isDrawing) { if let dog = model.wag.dog { RedrawView(draft: dog) } }
        .sheet(isPresented: $isEditing) { EditFactsSheet() }
    }

    private var diary: String {
        let count = model.wag.walks.count
        return count == 0 ? "Starts with your first walk" : "\(count) \(count == 1 ? "walk" : "walks") so far"
    }

    private func hero(_ dog: DogTag, height: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            Tone.blush
            DogView(dog.look, pose: .portrait, mood: .happy, ribbon: dog.space == .needsSpace)
                .frame(height: height * 0.78)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            Text(dog.name)
                .font(.display(56, .largeTitle)).lineLimit(1).minimumScaleFactor(0.4)
                .foregroundStyle(Tone.onBright)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 62)
                .accessibilityAddTraits(.isHeader)
            Button { isDrawing = true } label: {
                Label("Redraw", systemImage: "paintbrush.pointed")
                    .font(.wagStrong)
                    .foregroundStyle(Tone.onBright)
                    .padding(.horizontal, 18).frame(minHeight: 46)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.press)
            .padding(18)
        }
        .frame(height: height)
        .clipShape(.rect(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
    }

    private func facts(_ dog: DogTag) -> some View {
        Button { isEditing = true } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(dog.plainSummary).font(.wagName)
                    Spacer()
                    Text("Edit").font(.wagSmall).foregroundStyle(Tone.soft)
                }
                Wrap {
                    ForEach(DogTag.Play.allCases.filter(dog.plays.contains).map(\.word) + [dog.space.word, dog.treats.word], id: \.self) { word in
                        Text(word).font(.wagSmall).padding(.horizontal, 13).padding(.vertical, 8).background(Tone.quiet, in: .capsule)
                    }
                }
            }
            .foregroundStyle(Tone.ink)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Tone.card, in: .rect(cornerRadius: 26))
        }
        .accessibilityHint("Edit what's on the tag")
    }
}

private struct RedrawView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var draft: DogTag

    var body: some View {
        MakerView(look: $draft.look, breed: $draft.breed, title: draft.name, done: "Done") {
            model.change {
                $0.dog?.look = draft.look
                $0.dog?.breed = draft.breed
            }
            dismiss()
        }
        .overlay(alignment: .topTrailing) { RoundButton(title: "Close", icon: "xmark") { dismiss() }.padding(.trailing, 18).padding(.top, 6) }
    }
}

private struct EditFactsSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var tag: DogTag?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let dog = tag ?? model.wag.dog {
                    FactsForm(tag: Binding(get: { tag ?? dog }, set: { tag = $0 })).padding(20).readable()
                }
            }
            .background(Tone.paper)
            .navigationTitle("On the tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", role: .confirm) {
                        if let clean = tag?.cleaned() { model.change { $0.dog = clean } }
                        dismiss()
                    }
                    .disabled(tag.map { NameFilter.check($0.name) != .ok } ?? false)
                }
            }
        }
    }
}

/// Where you went and who came. It never leaves the phone.
struct DiaryView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Walk.ID?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if model.wag.walks.isEmpty {
                    VStack(spacing: 14) {
                        DogView(model.wag.dog?.look ?? Breed.all[0].look, trots: false).frame(maxWidth: 220)
                        Text("No walks yet").font(.wagHeading)
                        Text("Tap We're going on the Park tab and it's written down here.").font(.wagBody).foregroundStyle(Tone.soft).multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                }
                ForEach(model.wag.walks) { walk in entry(walk) }
                if !model.wag.walks.isEmpty { Text("Only on this phone. We keep the day, never the time.").font(.wagSmall).foregroundStyle(Tone.soft).padding(.top, 6) }
            }
            .foregroundStyle(Tone.ink)
            .padding(20)
            .readable()
        }
        .background(Tone.paper)
        .navigationTitle("Walk diary")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func entry(_ walk: Walk) -> some View {
        let isOpen = editing == walk.id
        let came = model.wag.friends.filter { walk.friends.contains($0.id) }
        return VStack(alignment: .leading, spacing: 14) {
            Button {
                Haptics.shared.tap()
                withAnimation(.snappy) { editing = isOpen ? nil : walk.id }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(walk.park).font(.wagName)
                        Text(walk.day.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.wagSmall).foregroundStyle(Tone.soft)
                        if !came.isEmpty { Text("With \(came.names)").font(.wagSmall).foregroundStyle(Tone.soft) }
                    }
                    Spacer()
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.wagSmall).foregroundStyle(Tone.soft)
                }
                .multilineTextAlignment(.leading)
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            if isOpen {
                if !model.wag.friends.isEmpty {
                    Choices(title: "Who came along?") {
                        Wrap { ForEach(model.wag.friends) { friend in
                            Chip(title: friend.tag.name, isOn: walk.friends.contains(friend.id)) { model.change { $0.toggle(friend.id, on: walk.id) } }
                        } }
                    }
                }
                Button("Remove from diary", role: .destructive) { withAnimation { model.change { $0.deleteWalk(walk.id) } } }
                    .font(.wagSmall).foregroundStyle(Tone.danger).frame(minHeight: 44)
            }
        }
        .padding(18)
        .background(Tone.card, in: .rect(cornerRadius: 26))
    }
}

/// Seven seconds with the back of your hand on the ground.
struct PawCheckView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = Step.ready
    @State private var left = 7
    @State private var run: Task<Void, Never>?

    private enum Step { case ready, counting, ask, fine, hot }

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                ZStack {
                    Circle().stroke(Tone.onBright.opacity(0.14), lineWidth: 20)
                    Circle().trim(from: 0, to: step == .ready ? 0 : step == .counting ? CGFloat(7 - left) / 7 : 1)
                        .stroke(Tone.onBright, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? nil : .linear(duration: step == .counting ? 1 : 0.2), value: left)
                    if step == .counting {
                        Text("\(left)").font(.display(96, .largeTitle)).contentTransition(.numericText(countsDown: true)).animation(.snappy, value: left)
                    } else {
                        Image(systemName: step == .hot ? "flame.fill" : step == .fine ? "checkmark" : "pawprint.fill").font(.system(size: 78, weight: .bold))
                    }
                }
                .frame(maxWidth: 260)
                .aspectRatio(1, contentMode: .fit)
                .padding(.top, 24)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(step == .counting ? "\(left) seconds left" : title)

                VStack(spacing: 8) {
                    Text(title).font(.wagTitle).minimumScaleFactor(0.6)
                    Text(words).font(.wagBody)
                }
                .multilineTextAlignment(.center)

                switch step {
                case .ready: Button("Start") { count() }.buttonStyle(.pill(.ink))
                case .counting: Button("Too hot, stop") { finish(.hot) }.buttonStyle(.pill(.ink))
                case .ask:
                    VStack(spacing: 10) {
                        Button("Comfortable") { finish(.fine) }.buttonStyle(.pill(.ink))
                        Button("Too hot") { finish(.hot) }.buttonStyle(.pill(.ink))
                    }
                case .fine, .hot: Button("Check again") { step = .ready }.buttonStyle(.pill(.ink))
                }
            }
            .foregroundStyle(Tone.onBright)
            .padding(24)
            .readable(440)
        }
        .environment(\.colorScheme, .light)
        .background { background.ignoresSafeArea().animation(.easeInOut(duration: 0.4), value: step) }
        .navigationTitle("Paw check")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { run?.cancel() }
    }

    private var background: Color {
        switch step {
        case .hot: Color(RGB(0xFFB09A))
        case .fine: Tone.meadow
        default: Tone.butter
        }
    }
    private var title: String {
        switch step {
        case .ready: "Hand on the ground"
        case .counting: "Keep it there"
        case .ask: "How was that?"
        case .fine: "Good to go"
        case .hot: "Too hot for paws"
        }
    }
    private var words: String {
        switch step {
        case .ready: "Put the back of your hand flat on the pavement for seven seconds."
        case .counting: "Take it away if it hurts. That's an answer too."
        case .ask: "If it was too hot for you, it's too hot for them."
        case .fine: "Bring water, and check again if the sun gets higher."
        case .hot: "Stick to grass and shade, or go early or late when the ground has cooled."
        }
    }

    private func count() {
        left = 7
        step = .counting
        run = Task {
            while left > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, step == .counting else { return }
                left -= 1
                Haptics.shared.tick()
            }
            finish(.ask)
        }
    }

    private func finish(_ next: Step) {
        run?.cancel()
        if next == .hot { Haptics.shared.no() } else { Haptics.shared.jingle() }
        withAnimation(.snappy) { step = next }
    }
}

struct FirstHelloView: View {
    private static let steps: [(title: String, words: String, colour: Color, dogs: [String])] = [
        ("Ask first", "Call out before you're close: \u{201C}Is yours happy to say hi?\u{201D} A yellow ribbon means give them room.", Tone.sky, ["golden"]),
        ("Pick neutral ground", "Somewhere neither dog thinks is theirs, with space to walk away.", Tone.butter, ["beagle", "pug"]),
        ("Keep leads loose", "A tight lead tells a dog something's wrong. Let it hang in a curve, and don't let two leads tangle.", Tone.blush, ["corgi"]),
        ("Three seconds, then away", "Let them sniff, count to three, and call yours back. If both turn round for more, let them.", Tone.lilac, ["shiba", "husky"]),
        ("Watch the whole dog", "Loose and wiggly is good. Stiff, staring, tucked tail or lip licking means it's time to go.", Tone.meadow, ["dalmatian"]),
        ("Walk side by side", "Still unsure? Walk the same way with a gap between you. It's the easiest hello there is.", Tone.sky, ["dachshund", "poodle"]),
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16)], spacing: 16) {
                ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .bottom, spacing: -30) {
                            ForEach(Array(step.dogs.enumerated()), id: \.offset) { i, id in
                                DogView(Breed.named(id).look, facing: i == 0 ? .right : .left, ribbon: index == 0, seed: index * 2 + i).frame(maxWidth: 170)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        Text("\(index + 1). \(step.title)").font(.wagHeading)
                        Text(step.words).font(.wagBody)
                    }
                    .foregroundStyle(Tone.onBright)
                    .padding(20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(step.colour, in: .rect(cornerRadius: 30))
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(20)
            Text("Worried about how your dog reacts? A qualified trainer or behaviourist can help.")
                .font(.wagSmall).foregroundStyle(Tone.soft).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.bottom, 24)
        }
        .background(Tone.paper)
        .navigationTitle("First hellos")
        .navigationBarTitleDisplayMode(.inline)
    }
}
