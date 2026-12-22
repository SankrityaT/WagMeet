import DogKit
import SwiftUI

/// Your phone nudges you, in your dog's voice. Nobody else ever knows when you walk.
struct RemindersView: View {
    @Environment(AppModel.self) private var model
    @State private var isRefused = false

    private var reminders: Reminders { model.wag.reminders }

    var body: some View {
        Page(title: "Reminders") {
            Picture(size: .short) { preview }
            Rows {
                slot("sun.max.fill", "Morning", \.morning, usual: 8 * 60)
                slot("moon.fill", "Evening", \.evening, usual: 18 * 60)
            }
            if isRefused {
                Card {
                    CardTitle(title: "Notifications are off")
                    Text("WagMeet can't remind you until they're allowed in Settings.").font(.wagBody).foregroundStyle(Tone.soft)
                    if let settings = URL(string: UIApplication.openNotificationSettingsURLString) { Link("Open Settings", destination: settings).buttonStyle(.pill(.quiet)) }
                }
            }
            if reminders.morning != nil || reminders.evening != nil { Titled(title: "On these days") { days } }
            Rows { shots }
            Text("Your \(Here.phone) does the reminding, so nobody else knows when you walk. Skipping a day is fine.").font(.wagSmall).foregroundStyle(Tone.soft)
        }
    }

    private var preview: some View {
        let words = ReminderKeeper.words(model.dogName, 1)
        return ZStack(alignment: .top) {
            if let dog = model.wag.dog {
                DogView(dog, pose: .peeking).frame(width: 128).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, -72)
            }
            HStack(spacing: Space.m) {
                if let dog = model.wag.dog {
                    DogView(dog, pose: .peeking, frozen: true).frame(width: 36).padding(.top, 6).frame(width: 40, height: 40, alignment: .top)
                        .background(Tone.ball).clipShape(.rect(cornerRadius: 10))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(words.title).font(.wagStrong).foregroundStyle(Tone.ink)
                    Text(words.body).font(.wagSmall).foregroundStyle(Tone.soft)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .padding(Space.m)
            .glassEffect(.regular, in: .rect(cornerRadius: 20))
            .padding(Space.l)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .accessibilityElement(children: .combine)
    }

    private func slot(_ icon: String, _ title: String, _ path: WritableKeyPath<Reminders, Int?>, usual: Int) -> some View {
        // In one line when there's room. Very large words get a line to themselves.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s) {
                RowWords(icon: icon, title: title).fixedSize()
                Spacer(minLength: 0)
                time(title, path)
                toggle(title, path, usual)
            }
            VStack(alignment: .leading, spacing: Space.s) {
                RowWords(icon: icon, title: title)
                HStack(spacing: Space.s) {
                    time(title, path)
                    Spacer(minLength: 0)
                    toggle(title, path, usual)
                }
            }
        }
        .rowRoom()
    }

    private var shots: some View {
        let due = model.wag.dog?.shots
        return Toggle(isOn: Binding(get: { reminders.shots && due != nil }, set: { on in Task { await remindOfShots(on) } })) {
            RowWords(icon: "cross.case.fill", title: "Shots", detail: due.map { "The first of \($0.word)" } ?? "Say when they run out on \(model.dogName)'s tag first")
        }
        .tint(Tone.leaf)
        .disabled(due == nil)
        .rowRoom()
    }

    private func remindOfShots(_ on: Bool) async {
        guard await isAllowed(on) else { return }
        Haptics.shared.tap()
        model.change { $0.reminders.shots = on }
    }

    @ViewBuilder private func time(_ title: String, _ path: WritableKeyPath<Reminders, Int?>) -> some View {
        if let minute = reminders[keyPath: path] {
            DatePicker("\(title) walk", selection: Binding(get: { Self.date(minute) }, set: { put(path, Self.minute($0)) }), displayedComponents: .hourAndMinute)
                .labelsHidden()
        }
    }

    private func toggle(_ title: String, _ path: WritableKeyPath<Reminders, Int?>, _ usual: Int) -> some View {
        Toggle("\(title) walk", isOn: Binding(get: { reminders[keyPath: path] != nil }, set: { on in Task { await turn(path, on ? usual : nil) } }))
            .labelsHidden().tint(Tone.leaf)
    }

    private var days: some View {
        let calendar = Calendar.current
        let order = (0..<7).map { ($0 + calendar.firstWeekday - 1) % 7 + 1 }
        return HStack(spacing: Space.xs) {
            ForEach(order, id: \.self) { day in
                let isOn = reminders.days.contains(day)
                Button {
                    Haptics.shared.tick()
                    model.change { wag in
                        var days = wag.reminders.days
                        if days.remove(day) == nil { days.insert(day) }
                        wag.reminders.days = days
                    }
                } label: {
                    Text(calendar.veryShortStandaloneWeekdaySymbols[day - 1]).font(.wagLabel).foregroundStyle(isOn ? Tone.paper : Tone.ink)
                        .frame(maxWidth: .infinity, minHeight: 44).background(isOn ? Tone.ink : Tone.sunk, in: .capsule).contentShape(.capsule)
                }
                .buttonStyle(.press)
                .accessibilityLabel(calendar.standaloneWeekdaySymbols[day - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private static func date(_ minute: Int) -> Date { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now }
    private static func minute(_ date: Date) -> Int { Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date) }

    private func put(_ path: WritableKeyPath<Reminders, Int?>, _ minute: Int?) { model.change { $0.reminders[keyPath: path] = minute } }

    /// Turning one on needs the phone's say. Turning one off never does.
    private func isAllowed(_ on: Bool) async -> Bool {
        guard on, !model.isDemo else { return true }
        isRefused = !(await ReminderKeeper.mayRemind())
        return !isRefused
    }

    private func turn(_ path: WritableKeyPath<Reminders, Int?>, _ minute: Int?) async {
        guard await isAllowed(minute != nil) else { return }
        Haptics.shared.tap()
        withAnimation(.snappy) { put(path, minute) }
    }
}
