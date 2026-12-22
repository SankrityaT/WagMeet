import DogKit
import SwiftUI

/// The few things another dog person would want to know.
struct FactsForm: View {
    @Binding var tag: DogTag

    static func trouble(_ name: String) -> String? {
        switch NameFilter.check(name) {
        case .ok, .empty: nil
        case .tooLong: "\(DogTag.maxName) letters or fewer, please."
        case .blocked: "Friends will see this one. Try another."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Field(title: "Name", hint: "Luna", text: $tag.name, trouble: Self.trouble(tag.name))
            Titled(title: "Age") {
                Wrap { ForEach(DogTag.Age.allCases, id: \.self) { age in Chip(title: age.word, isOn: tag.age == age) { tag.age = age } } }
            }
            Titled(title: "Loves, up to three") {
                Wrap {
                    ForEach(DogTag.Play.allCases, id: \.self) { play in
                        Chip(title: play.word, isOn: tag.plays.contains(play)) {
                            if tag.plays.contains(play) { tag.plays.remove(play) } else if tag.plays.count < DogTag.maxPlays { tag.plays.insert(play) } else { Haptics.shared.no() }
                        }
                    }
                }
            }
            Titled(title: "Meeting other dogs") {
                Wrap { ForEach(DogTag.Space.allCases, id: \.self) { space in Chip(title: space.word, isOn: tag.space == space) { withAnimation(.snappy) { tag.space = space } } } }
                Text(tag.space.detail).font(.wagSmall).foregroundStyle(Tone.soft)
            }
            Titled(title: "Treats from friends") {
                Wrap { ForEach(DogTag.Treats.allCases, id: \.self) { treat in Chip(title: treat.word, isOn: tag.treats == treat) { tag.treats = treat } } }
            }
        }
    }
}

/// Add a dog you've met whose human isn't on WagMeet. It stays on this phone.
struct RememberSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var tag = DogTag(name: "", look: Breed.all[0].look)
    @State private var isNaming = false

    var body: some View {
        MakerView(look: $tag.look, breed: $tag.breed, title: "Who did you meet?", done: "Next") { isNaming = true }
            .navigationDestination(isPresented: $isNaming) {
                Page(title: "What do you remember?") {
                    Picture(size: .short) { DogView(tag, mood: .happy).padding(.top, Space.l).padding(.bottom, Space.s) }
                    FactsForm(tag: $tag)
                    Text("Only you will see this. Please keep it about the dog.").font(.wagSmall).foregroundStyle(Tone.soft)
                } footer: {
                    Button("Add to the pack") {
                        let added = model.change { $0.remember(tag, at: $0.park, on: model.now) }
                        guard added != nil else { return Haptics.shared.no() }
                        Haptics.shared.jingle()
                        dismiss()
                    }
                    .buttonStyle(.pill)
                    .disabled(NameFilter.check(tag.name) != .ok)
                }
            }
            .closable { dismiss() }
            .interactiveDismissDisabled(isNaming)
    }
}
