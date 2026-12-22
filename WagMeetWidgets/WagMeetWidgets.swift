import ActivityKit
import DogKit
import SwiftUI
import WidgetKit

@main
struct WagMeetWidgets: WidgetBundle {
    var body: some Widget {
        WalkCard()
        ParkWidget()
        DogWidget()
        WeekWidget()
    }
}

/// The same few colours and type the app uses, for the places outside it.
enum Look {
    static let ball = Color(RGB(0xDDF03F)), onBall = Color(RGB(0x14281F))
    static func paper(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? RGB(0x1A2720) : RGB(0xF6F7F0)) }
    static func sunk(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? RGB(0x2F4137) : RGB(0xE6EADB)) }
    static func ink(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? RGB(0xEEF4E8) : RGB(0x14281F)) }
    static func soft(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? RGB(0xAEC0B4) : RGB(0x4F6157)) }
    static func leaf(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? RGB(0x5FB56E) : RGB(0x3F8C4C)) }
}

extension Font {
    static func bagel(_ size: CGFloat) -> Font { .custom("BagelFatOne-Regular", size: size) }
    static func figtree(_ size: CGFloat, _ weight: String = "SemiBold") -> Font { .custom("Figtree-\(weight)", size: size) }
}

/// The lock screen while you're out.
struct WalkCard: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkAttributes.self) { context in
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(context)).font(.bagel(21)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(watching(context.state)).font(.figtree(14)).foregroundStyle(Look.soft(.light)).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    home
                }
                HStack(alignment: .bottom, spacing: 10) {
                    dog(context.attributes).frame(width: 74)
                    scent(context.state)
                }
            }
            .foregroundStyle(Look.onBall)
            .padding(16)
            .activityBackgroundTint(Look.paper(.light))
            .activitySystemActionForegroundColor(Look.onBall)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { face(context).frame(width: 52) }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(context)).font(.bagel(18)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(watching(context.state)).font(.figtree(13)).foregroundStyle(.secondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) { home }
            } compactLeading: {
                face(context).frame(width: 24)
            } compactTrailing: {
                Label("\(context.state.watching)", systemImage: "eye").font(.figtree(14, "Bold")).foregroundStyle(Look.ball)
            } minimal: {
                face(context).frame(width: 22)
            }
            .keylineTint(Look.ball)
        }
    }

    private func dog(_ who: WalkAttributes) -> some View { DogView(who.look, mood: .happy, wearing: who.wearing, shadow: 0, frozen: true) }

    private func face(_ context: ActivityViewContext<WalkAttributes>) -> some View {
        DogView(context.attributes.look, pose: .peeking, wearing: context.attributes.wearing, frozen: true).accessibilityHidden(false).accessibilityLabel("\(context.attributes.name) is out")
    }

    private var home: some View {
        Button(intent: EndWalkIntent()) {
            Text("We're home").font(.figtree(14, "ExtraBold")).foregroundStyle(Look.onBall)
                .padding(.horizontal, 14).frame(minHeight: 44).background(Look.ball, in: .capsule)
        }
        .buttonStyle(.plain)
    }

    /// Fills by itself while the phone is in your pocket.
    @ViewBuilder private func scent(_ state: WalkAttributes.ContentState) -> some View {
        if let scent = state.scent {
            VStack(alignment: .leading, spacing: 6) {
                Text("On to something").font(.figtree(13)).foregroundStyle(Look.soft(.light))
                ProgressView(timerInterval: scent, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }.tint(Look.leaf(.light))
            }
            .padding(.bottom, 8)
        } else {
            Text("Taking it all in").font(.figtree(13)).foregroundStyle(Look.soft(.light)).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
        }
    }

    private func title(_ context: ActivityViewContext<WalkAttributes>) -> String {
        if context.isStale { return "\(context.attributes.name)'s walk is over" }
        return context.state.starts > .now ? "\(context.attributes.name)'s off at \(context.state.starts.formatted(date: .omitted, time: .shortened))" : "\(context.attributes.name)'s out"
    }

    private func watching(_ state: WalkAttributes.ContentState) -> String {
        let until = state.ends.formatted(date: .omitted, time: .shortened)
        switch state.watching {
        case 0: return "Nobody can see. Ends at \(until)."
        case 1: return "1 friend can see until \(until)"
        default: return "\(state.watching) friends can see until \(until)"
        }
    }
}
