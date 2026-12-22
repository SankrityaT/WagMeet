import CoreTransferable
import DogKit
import SwiftUI
import UniformTypeIdentifiers

/// Where you went and who came. It never leaves the phone unless you send it yourself.
struct WalksView: View {
    @Environment(AppModel.self) private var model
    @State private var month = Date.distantPast
    @State private var editing: Walk?

    private var wag: Wag { model.wag }

    var body: some View {
        Page(title: "Walks") {
            if wag.walks.isEmpty, wag.myWalk == nil {
                Picture { DogView(wag.dog ?? DogTag(name: "Luna", look: Breed.all[0].look), trots: false).padding(Space.xl) }
                Headline(title: "No walks yet", words: "Tap We're going on the Park tab, and the day gets a paw print here.")
            } else {
                MonthCard(month: $month)
                if let buddy = wag.bestBuddy, let park = wag.favouritePark {
                    HStack(spacing: Space.s) {
                        Stat(value: buddy.tag.name, words: "best walk buddy", font: .wagName)
                        Stat(value: park, words: "favourite park", font: .wagName)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                let walks = wag.walks(inMonthOf: month)
                if walks.isEmpty {
                    Text("Nothing written down for this month.").font(.wagBody).foregroundStyle(Tone.soft)
                } else {
                    Rows(inset: 68) {
                        ForEach(walks) { walk in
                            Button {
                                Haptics.shared.tap()
                                editing = walk
                            } label: { WalkRow(walk: walk) }.buttonStyle(.row)
                        }
                    }
                }
                Text("Only on this phone. We keep the day, never the time.").font(.wagSmall).foregroundStyle(Tone.soft)
            }
        }
        .toolbar {
            if !wag.walks.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: WalkList(wag), preview: SharePreview("\(model.dogName)'s walks")) { Label("Export walks", systemImage: "square.and.arrow.up") }
                }
            }
        }
        .sheet(item: $editing) { walk in WalkSheet(id: walk.id) }
        .onAppear { if month == .distantPast { month = model.now } }
    }
}

private struct WalkRow: View {
    let walk: Walk
    @Environment(AppModel.self) private var model

    var body: some View {
        let came = model.wag.friends.filter { walk.friends.contains($0.id) }
        HStack(spacing: Space.m) {
            Text(walk.day.formatted(.dateTime.day())).font(.wagStrong).foregroundStyle(Tone.ink)
                .frame(width: 40, height: 40).background(Tone.sunk, in: .circle)
            RowWords(title: walk.park, detail: came.isEmpty ? (walk.times > 1 ? walk.times.of("walk") : "Just the two of you") : "With \(came.names)")
            Spacer(minLength: 0)
            HStack(spacing: -8) { ForEach(Array(walk.finds.suffix(3).enumerated()), id: \.offset) { FindView($1).frame(width: 34) } }
        }
        .rowRoom()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(came))
        .accessibilityAddTraits(.isButton)
    }

    private func spoken(_ came: [Friend]) -> String {
        var parts = [walk.day.dayWord(model.now), walk.park]
        if !came.isEmpty { parts.append("with \(came.names)") }
        let finds = walk.finds.compactMap { Finds.named($0)?.name.lowercased() }
        if !finds.isEmpty { parts.append("found " + finds.formatted(.list(type: .and))) }
        return parts.joined(separator: ", ")
    }
}

/// A month of days, with a paw on the ones you got out.
private struct MonthCard: View {
    @Binding var month: Date
    @Environment(AppModel.self) private var model

    private var calendar: Calendar { .current }

    /// Nil for the empty places before the first.
    private var days: [Date?] {
        guard let span = calendar.dateInterval(of: .month, for: month), let count = calendar.range(of: .day, in: .month, for: month)?.count else { return [] }
        let lead = (calendar.component(.weekday, from: span.start) - calendar.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + (0..<count).map { calendar.date(byAdding: .day, value: $0, to: span.start) }
    }

    private var letters: [String] {
        let names = calendar.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { names[($0 + calendar.firstWeekday - 1) % 7] }
    }

    private func turn(_ by: Int) {
        Haptics.shared.tick()
        if let next = calendar.date(byAdding: .month, value: by, to: month) { withAnimation(.snappy) { month = next } }
    }

    var body: some View {
        let walked = model.wag.daysWalked(model.now), places = days
        let count = places.count { $0.map(walked.contains) ?? false }
        let isNow = calendar.isDate(month, equalTo: model.now, toGranularity: .month)
        let style: Date.FormatStyle = calendar.isDate(month, equalTo: model.now, toGranularity: .year) ? .dateTime.month(.wide) : .dateTime.month(.wide).year()
        Card {
            HStack(spacing: Space.xs) {
                Text(month.formatted(style)).font(.wagHeading).foregroundStyle(Tone.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text(count.of("day")).font(.wagSmall).foregroundStyle(Tone.soft).accessibilityLabel("\(count.of("day")) with a walk")
                arrow("chevron.left", "Month before") { turn(-1) }
                arrow("chevron.right", "Month after") { turn(1) }.disabled(isNow).opacity(isNow ? 0.3 : 1)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.xs), count: 7), spacing: 5) {
                ForEach(Array(letters.enumerated()), id: \.offset) { Text($1).font(.wagTiny).foregroundStyle(Tone.soft) }
                ForEach(Array(places.enumerated()), id: \.offset) { _, day in
                    if let day { cell(day, walked: walked.contains(day)) } else { Color.clear.aspectRatio(1, contentMode: .fit) }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .accessibilityHidden(true)
        }
    }

    private func arrow(_ icon: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundStyle(Tone.ink).frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(title)
        .padding(.vertical, -10)
    }

    private func cell(_ day: Date, walked: Bool) -> some View {
        let isToday = calendar.isDate(day, inSameDayAs: model.now)
        return ZStack {
            if walked {
                Circle().fill(Tone.sunk)
                Image(systemName: "pawprint.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(Tone.ink)
            } else {
                Text(day.formatted(.dateTime.day())).font(.wagSmall).foregroundStyle(day > model.now ? Tone.faint : Tone.soft)
            }
            if isToday { Circle().strokeBorder(Tone.ink, lineWidth: 2) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(1, contentMode: .fit)
    }
}

/// One line of the diary.
private struct WalkSheet: View {
    let id: Walk.ID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Page(title: "") {
            if let walk = model.wag.walks.first(where: { $0.id == id }) {
                Headline(title: walk.park, words: walk.day.dayWord(model.now).asOpening + (walk.times > 1 ? ", \(walk.times.of("walk"))" : ""))
                if !walk.finds.isEmpty {
                    Card {
                        CardTitle(title: "Came home with")
                        Wrap(spacing: Space.m) { ForEach(Array(walk.finds.enumerated()), id: \.offset) { FindView($1).frame(width: 64) } }
                        Text(walk.finds.compactMap { Finds.named($0)?.name }.formatted(.list(type: .and))).font(.wagSmall).foregroundStyle(Tone.soft)
                    }
                }
                if !model.wag.friends.isEmpty { Titled(title: "Who came along?") { Company(walk: walk) } }
            }
        } footer: {
            Button("Remove from walks") {
                guard let walk = model.wag.walks.first(where: { $0.id == id }) else { return }
                dismiss()
                model.tearOut(walk)
            }
            .buttonStyle(.pill(.danger))
        }
        .closable { dismiss() }
    }
}

/// The whole diary as a spreadsheet, for keeping.
nonisolated struct WalkList: Transferable {
    let text: String

    init(_ wag: Wag) {
        func quoted(_ words: String) -> String { "\"" + words.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let names = Dictionary(uniqueKeysWithValues: wag.friends.map { ($0.id, $0.tag.name) })
        let lines = wag.walks.map { walk in
            [walk.day.formatted(.iso8601.year().month().day()), walk.park, "\(walk.times)", walk.friends.compactMap { names[$0] }.joined(separator: ", "),
             walk.finds.compactMap { Finds.named($0)?.name }.joined(separator: ", ")].map(quoted).joined(separator: ",")
        }
        text = (["Day,Park,Walks,With,Found"] + lines).joined(separator: "\r\n")
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }.suggestedFileName("Walks.csv")
    }
}
