import ActivityKit
import Foundation
import WagCore

/// Keeps the lock screen card in step with the walk.
enum WalkCardKeeper {
    static func update(_ wag: Wag, watching: Int) {
        guard let walk = wag.myWalk, let dog = wag.dog, let starts = walk.starts else { return end() }
        // Nothing left to find today means no bar to watch.
        let scent = wag.scent(wag.outSince ?? starts) == nil ? nil : wag.outSince.map { $0...$0.addingTimeInterval(Wag.findAfter) }
        let state = WalkAttributes.ContentState(starts: starts, ends: walk.ends, watching: watching, scent: scent)
        let content = ActivityContent(state: state, staleDate: walk.ends)
        if !Activity<WalkAttributes>.activities.isEmpty {
            Task { await refresh(content) }
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            _ = try? Activity.request(attributes: WalkAttributes(name: dog.name, look: dog.look, wearing: dog.wearing), content: content)
        }
    }

    static func end() {
        Task { await finish() }
    }

    @concurrent nonisolated private static func refresh(_ content: ActivityContent<WalkAttributes.ContentState>) async {
        for activity in Activity<WalkAttributes>.activities where activity.content.state != content.state {
            await activity.update(content)
        }
    }

    @concurrent nonisolated private static func finish() async {
        for activity in Activity<WalkAttributes>.activities { await activity.end(nil, dismissalPolicy: .immediate) }
    }
}
