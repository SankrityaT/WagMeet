import DogKit
import SwiftUI

struct ParkView: View {
    @Environment(AppModel.self) private var model
    @State private var picked: Friend.ID?
    @State private var delay = Delay.now
    @State private var headroom: CGFloat = 120
    @State private var sheet: Sheet?
    var goSniff: () -> Void

    enum Delay: Int, CaseIterable, Identifiable {
        case now = 0, half = 30, hour = 60, two = 120
        var id: Int { rawValue }
        var word: String {
            switch self {
            case .now: "Now"
            case .half: "In 30 min"
            case .hour: "In an hour"
            case .two: "In 2 hours"
            }
        }
    }

    private enum Sheet: Identifiable { case park, audience; var id: Self { self } }

    private var wag: Wag { model.wag }
    private var here: [Friend] { wag.atThePark(model.now) }
    private var coming: [Friend] { wag.onTheirWay(model.now) }

    var body: some View {
        GeometryReader { geo in
            // Side by side when wide, stacked when tall.
            let isWide = geo.size.width > geo.size.height * 1.15 && geo.size.width > 640
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: -30))
            layout {
                scene
                    .overlay(alignment: .topLeading) { title.padding(.top, geo.safeAreaInsets.top) }
                    .ignoresSafeArea(edges: isWide ? [.top, .bottom, .leading] : .top)
                panel(isWide: isWide, room: geo.size)
            }
        }
        .background(Tone.paper)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .park: ParkNameSheet()
            case .audience: AudienceSheet()
            }
        }
        .onAppear { if wag.park == nil, wag.dog != nil { delay = .now } }
    }

    private var scene: some View {
        ParkScene(mine: wag.dog ?? DogTag(name: "Luna", look: Breed.named("husky").look), here: here, coming: coming,
                  isWalking: wag.myWalk != nil, sky: Sky(model.now), headroom: headroom, picked: $picked)
            .frame(minHeight: 200)
    }

    private var title: some View {
        Button { sheet = .park } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(wag.park ?? "Your park").font(.wagTitle).lineLimit(2).minimumScaleFactor(0.6)
                Text(status).font(.wagStrong)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Sky(model.now).colours.text)
            .padding(.horizontal, 24)
            .padding(.top, 10)
        }
        .buttonStyle(.press)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityHint("Change your park's name")
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { headroom = $0 }
    }

    private var status: String {
        if !here.isEmpty { return here.count == 1 ? "\(here[0].tag.name) is here" : "\(here.count) friends here now" }
        if !coming.isEmpty { return "\(coming.names) \(coming.count == 1 ? "is" : "are") on the way" }
        return "Nobody here yet"
    }

    // MARK: Panel

    private func panel(isWide: Bool, room: CGSize) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let walk = wag.myWalk { walking(walk) } else { ready }
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 20)
            .animation(.snappy, value: wag.myWalk)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: isWide ? min(room.width * 0.42, 420) : nil)
        .frame(maxHeight: isWide ? .infinity : room.height * 0.55)
        .fixedSize(horizontal: false, vertical: !isWide)
        .background(Tone.paper, in: .rect(topLeadingRadius: 32, bottomLeadingRadius: isWide ? 32 : 0, topTrailingRadius: isWide ? 0 : 32))
    }

    @ViewBuilder private var ready: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(model.dogName) wants out").font(.wagHeading).foregroundStyle(Tone.ink)
            whoSees
        }
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { when.frame(width: 128); go }
            VStack(spacing: 10) { when; go }
        }
    }

    private var when: some View {
        Menu {
            Picker("When", selection: $delay) {
                ForEach(Delay.allCases) { Text($0.word).tag($0) }
            }
        } label: {
            Text(delay.word)
                .font(.wagStrong)
                .foregroundStyle(Tone.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 56)
                .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(Tone.line, lineWidth: 2) }
                .contentShape(.rect(cornerRadius: 28))
        }
        .accessibilityLabel("When: \(delay.word)")
    }

    private var go: some View {
        Button("We're going") {
            guard let park = wag.park else { sheet = .park; return }
            Haptics.shared.jingle()
            model.change { $0.startWalk(.walk(park: park, starts: model.now.addingTimeInterval(Double(delay.rawValue) * 60), leavingNow: delay == .now), now: model.now) }
            delay = .now
        }
        .buttonStyle(.pill)
        .frame(minWidth: 150)
    }

    @ViewBuilder private func walking(_ walk: WalkNote) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(walk.hasStarted(model.now) ? "\(model.dogName)'s at the park" : "\(model.dogName)'s off at \(walk.starts?.clock ?? "")")
                .font(.wagHeading).foregroundStyle(Tone.ink)
            whoSees
            Text("Ends by itself at \(walk.ends.clock).").font(.wagBody).foregroundStyle(Tone.soft)
        }
        Button("We're home") {
            Haptics.shared.off()
            model.change { $0.endWalk() }
        }
        .buttonStyle(.pill(.quiet))
    }

    /// Names exactly who can see a walk. Always on screen, never a setting you have to go and find.
    private var whoSees: some View {
        Button { if wag.friends.isEmpty { goSniff() } else { sheet = .audience } } label: {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Image(systemName: wag.audience.isEmpty ? "eye.slash" : "eye").font(.wagSmall)
                Text(whoSeesWords).font(.wagBody).multilineTextAlignment(.leading)
            }
            .foregroundStyle(Tone.soft)
            .frame(minHeight: 32, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityHint("See and change who can see walks")
    }

    private var whoSeesWords: String {
        if wag.mayStillBeSeen, model.sharing == .trouble { return "No signal. Friends may still see your last walk until this gets through." }
        if wag.isQuiet { return "You're quiet. Nobody sees this." }
        if model.sharing == .notSetUp { return "Stays on this phone." }
        if wag.audience.isEmpty { return wag.friends.isEmpty ? "Only you. Sniff a friend to share walks." : "Only you see this." }
        if model.sharing == .trouble { return "Can't reach friends right now. Trying again." }
        return "Only \(wag.audience.names) can see."
    }
}

/// What do you call it? A name, never a location.
struct ParkNameSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var isTyping: Bool

    private var verdict: NameFilter.Verdict { NameFilter.check(name, max: WalkNote.maxPark) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Where do you two go?").font(.wagHeading)
                Text("Use the name your friends know. WagMeet never asks for your location.").font(.wagBody).foregroundStyle(Tone.soft)
                TextField("Willow Park", text: $name)
                    .font(.wagStrong)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 56)
                    .background(Tone.card, in: .rect(cornerRadius: 20))
                    .focused($isTyping)
                    .submitLabel(.done)
                    .onSubmit(save)
                if verdict == .blocked || verdict == .tooLong {
                    Text(verdict == .tooLong ? "A little shorter, please." : "Friends can see this one. Try another.")
                        .font(.wagSmall).foregroundStyle(Tone.danger)
                }
                Button("Save", action: save).buttonStyle(.pill).disabled(verdict != .ok)
            }
            .foregroundStyle(Tone.ink)
            .padding(24)
            .readable()
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Tone.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { name = model.wag.park ?? ""; isTyping = true }
    }

    private func save() {
        guard verdict == .ok else { return }
        model.change { $0.park = NameFilter.tidy(name) }
        dismiss()
    }
}
