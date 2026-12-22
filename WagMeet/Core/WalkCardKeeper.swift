import ActivityKit
import Foundation
import WagCore

/// Keeps the lock screen card in step with the walk.
enum WalkCardKeeper {
    static func update(_ wag: Wag) {
        guard let walk = wag.myWalk, let dog = wag.dog, let starts = walk.starts else { return end() }
        let state = WalkAttributes.ContentState(starts: starts, ends: walk.ends, watching: wag.audience.count)
        let content = ActivityContent(state: state, staleDate: walk.ends)
        if let running = Activity<WalkAttributes>.activities.first {
            guard running.content.state != state else { return }
            Task { await running.update(content) }
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            _ = try? Activity.request(attributes: WalkAttributes(name: dog.name, look: dog.look), content: content)
        }
    }

    static func end() {
        for activity in Activity<WalkAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
