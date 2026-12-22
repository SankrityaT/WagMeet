import DogKit
import SwiftUI

/// One switch per dog. This is the whole of who can see your walks.
struct AudienceSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var sniffed: [Friend] { model.wag.friends.filter(\.hasSniffed) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    QuietToggle()
                    if sniffed.isEmpty {
                        Text("Nobody can see your walks. Once you've sniffed a dog in person, you can choose to share with them here.")
                            .font(.wagBody).foregroundStyle(Tone.soft)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(sniffed) { friend in
                                WalkBuddyRow(friend: friend)
                                if friend.id != sniffed.last?.id { Divider().overlay(Tone.line) }
                            }
                        }
                        .padding(.horizontal, 18)
                        .background(Tone.card, in: .rect(cornerRadius: 26))
                        Text("Walk buddies see that you're going, the park's name and roughly when. They never see where you are, and it's gone when the walk ends.")
                            .font(.wagSmall).foregroundStyle(Tone.soft)
                    }
                }
                .padding(20)
                .readable()
            }
            .background(Tone.paper)
            .navigationTitle("Who sees walks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", role: .confirm) { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

struct WalkBuddyRow: View {
    let friend: Friend
    @Environment(AppModel.self) private var model

    var body: some View {
        Toggle(isOn: Binding(get: { friend.isWalkBuddy }, set: { on in
            Haptics.shared.tap()
            model.change { $0.setWalkBuddy(friend.id, on) }
        })) {
            HStack(spacing: 12) {
                DogView(friend.tag.look, pose: .peeking, seed: friend.tag.name.count)
                    .frame(width: 44)
                    .frame(width: 52, height: 52, alignment: .top)
                    .background(Tone.sky)
                    .clipShape(.circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(friend.tag.name).font(.wagName).foregroundStyle(Tone.ink)
                    Text(friend.isWalkBuddy ? "Sees your walks" : "Can't see your walks").font(.wagSmall).foregroundStyle(Tone.soft)
                }
            }
        }
        .tint(Tone.meadow)
        .disabled(!model.wag.isAdult)
        .padding(.vertical, 10)
    }
}

struct QuietToggle: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Toggle(isOn: Binding(get: { model.wag.isQuiet }, set: { on in
            Haptics.shared.off()
            model.change { $0.setQuiet(on) }
        })) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Go quiet").font(.wagName).foregroundStyle(Tone.ink)
                Text("Nobody sees your walks, and you don't see theirs. Nobody is told.").font(.wagSmall).foregroundStyle(Tone.soft)
            }
        }
        .tint(Tone.meadow)
        .padding(18)
        .background(Tone.card, in: .rect(cornerRadius: 26))
    }
}
