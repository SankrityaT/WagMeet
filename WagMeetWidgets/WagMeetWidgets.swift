import ActivityKit
import DogKit
import SwiftUI
import WidgetKit

@main
struct WagMeetWidgets: WidgetBundle {
    var body: some Widget { WalkCard() }
}

struct WalkCard: Widget {
    private static let ball = Color(RGB(0xDDF03F)), pine = Color(RGB(0x14281F)), paper = Color(RGB(0xF4F8EF)), soft = Color(RGB(0x4A6155))

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkAttributes.self) { context in
            HStack(spacing: 14) {
                DogView(context.attributes.look, mood: .happy, shadow: 0, frozen: true).frame(width: 92)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title(context)).font(.custom("BagelFatOne-Regular", size: 21)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(watching(context.state)).font(.custom("Figtree-SemiBold", size: 14)).foregroundStyle(Self.soft).lineLimit(2)
                }
                Spacer(minLength: 0)
                home
            }
            .foregroundStyle(Self.pine)
            .padding(16)
            .activityBackgroundTint(Self.paper)
            .activitySystemActionForegroundColor(Self.pine)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { face(context).frame(width: 52) }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(context)).font(.custom("BagelFatOne-Regular", size: 18)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(watching(context.state)).font(.custom("Figtree-SemiBold", size: 13)).foregroundStyle(.secondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.trailing) { home }
            } compactLeading: {
                face(context).frame(width: 24)
            } compactTrailing: {
                Label("\(context.state.watching)", systemImage: "eye").font(.custom("Figtree-Bold", size: 14)).foregroundStyle(Self.ball)
            } minimal: {
                face(context).frame(width: 22)
            }
            .keylineTint(Self.ball)
        }
    }

    private func face(_ context: ActivityViewContext<WalkAttributes>) -> some View {
        DogView(context.attributes.look, pose: .peeking, frozen: true).accessibilityHidden(false).accessibilityLabel("\(context.attributes.name) is out")
    }

    private var home: some View {
        Button(intent: EndWalkIntent()) {
            Text("We're home").font(.custom("Figtree-ExtraBold", size: 14)).foregroundStyle(Self.pine)
                .padding(.horizontal, 14).frame(minHeight: 44).background(Self.ball, in: .capsule)
        }
        .buttonStyle(.plain)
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
