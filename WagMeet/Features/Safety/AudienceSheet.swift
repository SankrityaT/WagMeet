import DogKit
import SwiftUI

/// One switch per dog. This is the whole of who can see your walks.
struct AudienceSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var sniffed: [Friend] { model.wag.friends.filter(\.hasSniffed) }

    var body: some View {
        Page(title: "Who sees walks") {
            if model.sharing == .notSetUp {
                Card {
                    CardTitle(title: "Nobody, for now")
                    Text("This version can't share walks yet. What you choose here is kept for later.").font(.wagBody).foregroundStyle(Tone.soft)
                }
            }
            Rows { QuietToggle() }
            if sniffed.isEmpty {
                Text("Once you've sniffed a dog in person, you can choose to share walks with them here.").font(.wagBody).foregroundStyle(Tone.soft)
            } else {
                Rows(inset: 72) { ForEach(sniffed) { WalkBuddyRow(friend: $0) } }
                Text("They see that you're going, the park's name and roughly when. Nothing comes from your \(Here.phone)'s location, and it's gone when the walk ends.")
                    .font(.wagSmall).foregroundStyle(Tone.soft)
            }
        }
        .closable { dismiss() }
    }
}

struct WalkBuddyRow: View {
    let friend: Friend
    @Environment(AppModel.self) private var model

    private var words: String {
        guard friend.isWalkBuddy else { return "Can't see your walks" }
        return model.sharing == .notSetUp ? "Will see walks once sharing is on" : "Sees your walks"
    }

    var body: some View {
        Toggle(isOn: Binding(get: { friend.isWalkBuddy }, set: { on in
            Haptics.shared.tap()
            model.change { $0.setWalkBuddy(friend.id, on) }
        })) {
            HStack(spacing: Space.m) {
                DogFace(tag: friend.tag)
                RowWords(title: friend.tag.name, detail: words)
            }
        }
        .tint(Tone.leaf)
        .disabled(!model.wag.isAdult)
        .rowRoom()
    }
}

struct QuietToggle: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Toggle(isOn: Binding(get: { model.wag.isQuiet }, set: { on in
            Haptics.shared.off()
            model.change { $0.setQuiet(on) }
        })) { RowWords(icon: "moon.zzz.fill", title: "Go quiet", detail: "Nobody sees your walks and you don't see theirs. Nobody is told.") }
            .tint(Tone.leaf)
            .rowRoom()
    }
}
