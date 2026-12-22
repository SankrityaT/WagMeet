import DogKit
import StoreKit
import SwiftUI

/// Home. Your dog, the park, and one button.
struct ParkView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    @State private var picked: Friend.ID?
    @State private var delay = Delay.now
    @State private var sheet: Sheet?
    @State private var brought: Find?
    var goSniff: () -> Void

    enum Delay: Int, CaseIterable, Identifiable {
        case now = 0, half = 30, hour = 60, two = 120
        var id: Int { rawValue }
        var word: String {
            switch self {
            case .now: "Now"
            case .half: "30 min"
            case .hour: "1 hour"
            case .two: "2 hours"
            }
        }
    }

    private enum Sheet: Identifiable { case park, audience, paws; var id: Self { self } }

    private var wag: Wag { model.wag }
    private var here: [Friend] { wag.atThePark(model.now) }
    private var coming: [Friend] { wag.onTheirWay(model.now) }

    var body: some View {
        TabPage(title: title, subtitle: subtitle, width: 980) {
            Columns {
                Picture {
                    ParkScene(mine: wag.dog ?? DogTag(name: "Luna", look: Breed.named("husky").look), here: here, coming: coming,
                              isWalking: wag.myWalk?.hasStarted(model.now) == true, sky: Sky(model.now), season: model.season, picked: $picked)
                }
            } second: {
                if let find = model.atTheDoor { door(find) }
                Card(spacing: 14) { if let walk = wag.myWalk { walking(walk) } else { ready } }
                    .animation(reduceMotion ? nil : .snappy, value: wag.myWalk)
                if isSunny { paws }
                WeekCard()
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .park: ParkNameSheet()
            case .audience: AudienceSheet()
            case .paws: PawCheckView().closable { self.sheet = nil }
            }
        }
        .fullScreenCover(item: $brought, onDismiss: askToRate) { BroughtView(find: $0) }
    }

    /// Apple's own question, asked once, after a handful of walks.
    private func askToRate() {
        guard !model.isDemo, model.change({ $0.askToRate() }) else { return }
        requestReview()
    }

    // MARK: What your dog is up to

    private var title: String {
        guard let walk = wag.myWalk else { return "\(model.dogName) wants out" }
        return walk.hasStarted(model.now) ? "\(model.dogName)'s at the park" : "\(model.dogName)'s off at \(walk.starts?.clock ?? "")"
    }

    private var subtitle: String {
        let park = wag.park ?? "the park"
        if wag.myWalk != nil {
            if !here.isEmpty { return "With \(here.names)" }
            if !coming.isEmpty { return "\(coming.names) \(coming.count == 1 ? "is" : "are") on the way" }
            return wag.myWalk?.hasStarted(model.now) == true ? "Just the two of you" : "Going to \(park)"
        }
        if here.count == 1 { return "\(here[0].tag.name) is out now" }
        if !here.isEmpty { return "\(here.count) friends are out now" }
        if !coming.isEmpty { return "\(coming.names) \(coming.count == 1 ? "is" : "are") heading out" }
        return wag.park.map { "\($0) is all yours" } ?? "Say when, and off you go"
    }

    // MARK: Going out

    @ViewBuilder private var ready: some View {
        Pick("When", Delay.allCases, choice: $delay) { $0.word }
        whoSees
        Button("We're going") {
            guard let park = wag.park else { sheet = .park; return }
            Haptics.shared.jingle()
            model.change { $0.startWalk(.walk(park: park, starts: model.now.addingTimeInterval(Double(delay.rawValue) * 60), leavingNow: delay == .now), now: model.now) }
            delay = .now
        }
        .buttonStyle(.pill)
    }

    @ViewBuilder private func walking(_ walk: WalkNote) -> some View {
        if walk.hasStarted(model.now) {
            TimelineView(.periodic(from: .now, by: 5)) { context in scent(model.isDemo ? model.now : context.date) }
        }
        whoSees
        Button(walk.hasStarted(model.now) ? "We're home" : "Never mind") {
            Haptics.shared.off()
            brought = model.comeHome()
        }
        .buttonStyle(.pill(walk.hasStarted(model.now) ? .go : .quiet))
        Text("Ends by itself at \(walk.ends.clock), in case you forget.").font(.wagSmall).foregroundStyle(Tone.soft)
            .frame(maxWidth: .infinity).multilineTextAlignment(.center)
    }

    private func scent(_ now: Date) -> some View {
        let trail = wag.scent(now)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: Space.m) {
                Image(systemName: trail == 1 ? "gift.fill" : "nose.fill").font(.system(size: 22, weight: .semibold)).foregroundStyle(Tone.soft)
                    .frame(width: 52, height: 52).background(Tone.sunk, in: .rect(cornerRadius: Corner.small)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(scentTitle(trail)).font(.wagStrong).foregroundStyle(Tone.ink)
                    Text(scentWords(trail)).font(.wagSmall).foregroundStyle(Tone.soft)
                }
            }
            .accessibilityElement(children: .combine)
            if let trail { Bar(value: trail).animation(.linear(duration: 0.4), value: trail) }
        }
    }

    private func scentTitle(_ trail: Double?) -> String {
        guard let trail else { return "\(model.dogName) is taking it all in" }
        return trail >= 1 ? "\(model.dogName) has something" : "\(model.dogName) is on to something"
    }

    private func scentWords(_ trail: Double?) -> String {
        guard let trail else { return "Three finds is plenty for one day" }
        return trail >= 1 ? "You'll see what when you're home" : "Stay out \(minutes(trail)) to see what"
    }

    private func minutes(_ trail: Double) -> String { max(Int((Wag.findAfter / 60 * (1 - trail)).rounded(.up)), 1).of("more minute") }

    /// Names exactly who can see a walk. Always on screen, never a setting you have to go and find.
    private var whoSees: some View {
        Button { if wag.friends.isEmpty { goSniff() } else { sheet = .audience } } label: {
            HStack(spacing: Space.s) {
                Image(systemName: model.audience.isEmpty ? "eye.slash" : "eye").font(.system(size: 16, weight: .semibold)).frame(width: 24).accessibilityHidden(true)
                Text(whoSeesWords).font(.wagBody).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Tone.faint).accessibilityHidden(true)
            }
            .foregroundStyle(Tone.soft)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.row)
        .accessibilityHint("See and change who can see walks")
    }

    private var whoSeesWords: String {
        if wag.mayStillBeSeen, model.sharing == .trouble { return "No signal. Friends may still see your last walk until this gets through." }
        if wag.isQuiet { return "You're quiet. Nobody sees this." }
        if model.sharing == .notSetUp { return "Only you. It stays on this \(Here.phone)." }
        if wag.audience.isEmpty { return wag.friends.isEmpty ? "Only you. Sniff a friend to share walks." : "Only you see this" }
        if model.sharing == .trouble { return "Can't reach friends right now. Trying again." }
        return "Seen by \(wag.audience.names)"
    }

    /// A summer's day, going by the date and the clock. Pavements burn paws long before they burn shoes.
    private var isSunny: Bool { wag.myWalk == nil && Season(model.now) == .summer && (10..<19).contains(Calendar.current.component(.hour, from: model.now)) }

    private var paws: some View {
        Button {
            Haptics.shared.tap()
            sheet = .paws
        } label: { Rows { LinkRow(icon: "sun.max.fill", title: "Sunny out?", detail: "Check the ground before paws do") } }
            .buttonStyle(.row)
    }

    /// Something came home while you weren't looking.
    private func door(_ find: Find) -> some View {
        Button {
            Haptics.shared.tap()
            brought = find
        } label: {
            Rows {
                LinkRow(icon: "gift.fill", title: "\(model.dogName) brought you something", detail: "It's by the door")
            }
        }
        .buttonStyle(.row)
    }
}

/// One column on a phone, two side by side when there's room.
struct Columns<First: View, Second: View>: View {
    @ViewBuilder var first: First
    @ViewBuilder var second: Second
    @State private var width: CGFloat = 0

    var body: some View {
        let layout = width > 640 ? AnyLayout(HStackLayout(alignment: .top, spacing: Space.page)) : AnyLayout(VStackLayout(alignment: .leading, spacing: Space.l))
        layout {
            VStack(alignment: .leading, spacing: Space.l) { first }.frame(maxWidth: .infinity).environment(\.isBesideWords, width > 640)
            VStack(alignment: .leading, spacing: Space.l) { second }.frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

/// A paw for each day you got out. An empty one is just a day.
struct WeekCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let week = model.wag.week(model.now), count = week.count { $0.walked }
        Card(spacing: 14) {
            CardTitle(title: "This week", fact: count == 0 ? nil : count.of("day") + " out")
            HStack(spacing: 0) {
                ForEach(week, id: \.day) { day, walked in
                    let isToday = Calendar.current.isDate(day, inSameDayAs: model.now)
                    VStack(spacing: 6) {
                        PawDay(walked: walked, isToday: isToday)
                        Text(day.formatted(.dateTime.weekday(.narrow))).font(.wagTiny).foregroundStyle(isToday ? Tone.ink : Tone.soft)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("This week, \(count.of("day")) out")
    }
}

struct PawDay: View {
    let walked: Bool
    var isToday = false
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: "pawprint.fill")
            .font(.system(size: size * 0.44, weight: .bold))
            .foregroundStyle(walked ? Tone.ink : .clear)
            .frame(width: size, height: size)
            .background(Tone.sunk, in: .circle)
            .overlay { if isToday { Circle().strokeBorder(Tone.ink, lineWidth: 2) } }
    }
}

/// What do you call it? A name, never a location.
struct ParkNameSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    private var verdict: NameFilter.Verdict { NameFilter.check(name, max: WalkNote.maxPark) }
    private var trouble: String? {
        switch verdict {
        case .tooLong: "A little shorter, please."
        case .blocked: "Friends can see this one. Try another."
        case .ok, .empty: nil
        }
    }

    var body: some View {
        Page(title: "Your park") {
            Headline(title: "Where do you two go?", words: "Use the name your friends know. WagMeet never asks for your location.")
            Field(title: "Park", hint: "Willow Park", text: $name, trouble: trouble, focuses: true, submit: save)
        } footer: {
            Button("Save", action: save).buttonStyle(.pill).disabled(verdict != .ok)
        }
        .closable { dismiss() }
        .presentationDetents([.medium, .large])
        .onAppear { name = model.wag.park ?? "" }
    }

    private func save() {
        guard verdict == .ok else { return }
        model.change { $0.park = NameFilter.tidy(name) }
        dismiss()
    }
}
