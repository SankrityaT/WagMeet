import DogKit
import SwiftUI
import WidgetKit

// Only ever your own dog and your own week. Anyone next to you can read a Home Screen, so there
// are no friends here, no parks and no times.

nonisolated struct GlanceEntry: TimelineEntry {
    let date: Date
    let glance: Glance?
}

/// The picture changes with the light, so there is an entry for each time of day.
nonisolated struct GlanceSource: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry { GlanceEntry(date: .now, glance: Glance.sample) }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        completion(GlanceEntry(date: .now, glance: Glance.load() ?? (context.isPreview ? Glance.sample : nil)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let glance = Glance.load(), now = Date.now, calendar = Calendar.current
        let changes = (0...1).flatMap { day in
            [0, 5, 8, 17, 20].compactMap { hour in calendar.date(byAdding: .day, value: day, to: now).flatMap { calendar.date(bySettingHour: hour, minute: 0, second: 0, of: $0) } }
        }
        let dates = [now] + changes.filter { $0 > now }
        completion(Timeline(entries: dates.map { GlanceEntry(date: $0, glance: glance) }, policy: .atEnd))
    }
}

/// Before there is a dog to show.
private struct NoDog: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Text("Open WagMeet to draw your dog").font(.figtree(14, "Bold")).foregroundStyle(Look.soft(scheme)).multilineTextAlignment(.center).padding()
            .containerBackground(Look.paper(scheme), for: .widget)
    }
}

/// Your dog in the park, whatever the season and the time of day.
struct ParkWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "park", provider: GlanceSource()) { entry in
            Group { if let glance = entry.glance { InThePark(glance: glance, date: entry.date) } else { NoDog() } }.widgetURL(URL(string: "wagmeet://park"))
        }
        .configurationDisplayName("The park")
        .description("Your dog, out in whatever weather the park is having.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }

    private struct InThePark: View {
        let glance: Glance
        let date: Date

        var body: some View {
            GeometryReader { geo in
                let dog = min(geo.size.height * 1.02, geo.size.width * 0.52)
                DogView(glance.look, mood: .happy, gaze: CGPoint(x: 9, y: -2), wearing: glance.wearing, frozen: true)
                    .frame(width: dog)
                    .position(x: geo.size.width * 0.36, y: geo.size.height * 0.95 - dog * 0.352)
            }
            .containerBackground(for: .widget) {
                GeometryReader { geo in
                    Scenery(sky: Sky(date), season: glance.hasSeasons ? Season(date) : .summer, horizon: geo.size.height * 0.4, unit: min(geo.size.width / 390, geo.size.height / 250), isStill: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(glance.name) in the park")
        }
    }
}

/// Just your dog, looking at you.
struct DogWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "dog", provider: GlanceSource()) { entry in
            Group { if let glance = entry.glance { Portrait(glance: glance) } else { NoDog() } }.widgetURL(URL(string: "wagmeet://me"))
        }
        .configurationDisplayName("Your dog")
        .description("Looking at you, hopefully.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
        .contentMarginsDisabled()
    }

    private struct Portrait: View {
        let glance: Glance
        @Environment(\.widgetFamily) private var family

        var body: some View {
            Group {
                if family == .accessoryCircular {
                    ZStack {
                        AccessoryWidgetBackground()
                        DogView(glance.look, pose: .peeking, wearing: glance.wearing, frozen: true).frame(width: 46).offset(y: 9)
                    }
                    .clipShape(.circle)
                } else {
                    DogView(glance.look, pose: .portrait, mood: .happy, wearing: glance.wearing, frozen: true)
                        .padding(.top, 26).padding(.bottom, -8)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
            .containerBackground(Look.ball, for: .widget)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(glance.name)
        }
    }
}

/// A paw for each day you got out.
struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "week", provider: GlanceSource()) { entry in
            Group { if let glance = entry.glance { Week(glance: glance, date: entry.date) } else { NoDog() } }.widgetURL(URL(string: "wagmeet://me"))
        }
        .configurationDisplayName("This week")
        .description("A paw for each day you got out.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }

    private struct Week: View {
        let glance: Glance
        let date: Date
        @Environment(\.widgetFamily) private var family
        @Environment(\.colorScheme) private var scheme

        private var walked: [Bool] { glance.walks(date) }
        private var count: Int { walked.count { $0 } }
        private var words: String { "\(count) \(count == 1 ? "day" : "days") out" }

        var body: some View {
            Group {
                if family == .accessoryRectangular {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(words).font(.figtree(16, "Bold"))
                        HStack(spacing: 4) { ForEach(0..<7, id: \.self) { Image(systemName: walked[$0] ? "pawprint.fill" : "circle").font(.system(size: 12, weight: .bold)) } }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("This week").font(.figtree(13, "Bold")).foregroundStyle(Look.soft(scheme))
                        Text(words).font(.figtree(21, "ExtraBold")).foregroundStyle(Look.ink(scheme)).lineLimit(1).minimumScaleFactor(0.6)
                        Spacer(minLength: 0)
                        HStack(alignment: .bottom, spacing: 0) {
                            Grid(horizontalSpacing: 4, verticalSpacing: 4) {
                                GridRow { ForEach(0..<4, id: \.self) { paw($0) } }
                                GridRow { ForEach(4..<7, id: \.self) { paw($0) } }
                            }
                            Spacer(minLength: 0)
                            if let find = glance.lastFind { FindView(find).frame(width: 40) }
                        }
                    }
                }
            }
            .containerBackground(Look.paper(scheme), for: .widget)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("This week, \(words)")
        }

        private func paw(_ i: Int) -> some View {
            Image(systemName: "pawprint.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(walked[i] ? Look.ink(scheme) : .clear)
                .frame(width: 22, height: 22).background(Look.sunk(scheme), in: .circle)
        }
    }
}
