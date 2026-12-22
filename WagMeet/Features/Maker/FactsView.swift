import DogKit
import SwiftUI

/// The few things another dog person would want to know.
struct FactsForm: View {
    @Binding var tag: DogTag
    @FocusState private var isTyping: Bool

    static func trouble(_ name: String) -> String? {
        switch NameFilter.check(name) {
        case .ok, .empty: nil
        case .tooLong: "\(DogTag.maxName) letters or fewer, please."
        case .blocked: "Friends will see this one. Try another."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Choices(title: "Name") {
                TextField("Luna", text: $tag.name)
                    .font(.display(24, .title2))
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isTyping)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 60)
                    .background(Tone.card, in: .rect(cornerRadius: 22))
                if let trouble = Self.trouble(tag.name) { Text(trouble).font(.wagSmall).foregroundStyle(Tone.danger) }
            }
            Choices(title: "Age") {
                Wrap { ForEach(DogTag.Age.allCases, id: \.self) { age in Chip(title: age.word, isOn: tag.age == age) { tag.age = age } } }
            }
            Choices(title: "Loves (up to \(DogTag.maxPlays))") {
                Wrap {
                    ForEach(DogTag.Play.allCases, id: \.self) { play in
                        Chip(title: play.word, isOn: tag.plays.contains(play)) {
                            if tag.plays.contains(play) { tag.plays.remove(play) } else if tag.plays.count < DogTag.maxPlays { tag.plays.insert(play) } else { Haptics.shared.no() }
                        }
                    }
                }
            }
            Choices(title: "Meeting other dogs") {
                Wrap { ForEach(DogTag.Space.allCases, id: \.self) { space in Chip(title: space.word, isOn: tag.space == space) { withAnimation(.snappy) { tag.space = space } } } }
                Text(tag.space.detail).font(.wagSmall).foregroundStyle(Tone.soft)
            }
            Choices(title: "Treats from friends") {
                Wrap { ForEach(DogTag.Treats.allCases, id: \.self) { treat in Chip(title: treat.word, isOn: tag.treats == treat) { tag.treats = treat } } }
            }
        }
        .foregroundStyle(Tone.ink)
    }
}

/// Add a dog you've met whose human isn't on WagMeet. It stays on this phone.
struct RememberSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var tag = DogTag(name: "", look: Breed.all[0].look)
    @State private var isNaming = false

    var body: some View {
        NavigationStack {
            MakerView(look: $tag.look, breed: $tag.breed, title: "Who did you meet?", done: "Next") { isNaming = true }
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close", systemImage: "xmark") { dismiss() } } }
                .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $isNaming) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            DogView(tag.look, mood: .happy, ribbon: tag.space == .needsSpace).frame(maxWidth: 220).frame(maxWidth: .infinity)
                            FactsForm(tag: $tag)
                            Text("Only you will see this. Please keep it about the dog.").font(.wagSmall).foregroundStyle(Tone.soft)
                            Button("Add to the pack") {
                                let added = model.change { $0.remember(tag, at: $0.park, on: model.now) }
                                guard added != nil else { return Haptics.shared.no() }
                                Haptics.shared.jingle()
                                dismiss()
                            }
                            .buttonStyle(.pill)
                            .disabled(NameFilter.check(tag.name) != .ok)
                        }
                        .padding(20)
                        .readable()
                    }
                    .background(Tone.paper)
                }
        }
        .interactiveDismissDisabled(isNaming)
    }
}
