import DogKit
import SwiftUI

/// Your dog's own page, and the useful things for a walk.
struct MeView: View {
    @Environment(AppModel.self) private var model
    @State private var cover: Cover?
    @State private var isEditing = false
    var go: (RootView.Tab) -> Void

    private enum Cover: Identifiable { case drawing, dressing, sharing; var id: Self { self } }

    private var wag: Wag { model.wag }

    var body: some View {
        NavigationStack {
            TabPage(title: model.dogName, subtitle: wag.dog?.plainSummary, width: 980) {
                NavigationLink { SettingsView() } label: { RoundGlyph(icon: "gearshape.fill") }
                    .buttonStyle(.press)
                    .accessibilityLabel("Settings")
            } content: {
                Columns {
                    if let dog = wag.dog {
                        Picture { DogPortrait(tag: dog) }
                            .overlay(alignment: .bottom) {
                                HStack {
                                    PictureButton(title: "Redraw", icon: "paintbrush.pointed.fill") { cover = .drawing }
                                    Spacer(minLength: Space.s)
                                    PictureButton(title: "Dress up", icon: "tshirt.fill", isNew: !wag.newInCloset.isEmpty) { cover = .dressing }
                                }
                                .padding(Space.m)
                            }
                    }
                    HStack(spacing: Space.s) {
                        Stat(value: "\(wag.walkTotal)", words: wag.walkTotal == 1 ? "walk" : "walks")
                        Button { go(.pack) } label: { Stat(value: "\(wag.friends.count)", words: wag.friends.count == 1 ? "friend" : "friends") }.buttonStyle(.press)
                        Button { go(.finds) } label: { Stat(value: "\(wag.found.count)", words: wag.found.count == 1 ? "find" : "finds") }.buttonStyle(.press)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } second: {
                    Rows {
                        NavigationLink { WalksView() } label: { LinkRow(icon: "calendar", title: "Walks", detail: lastWalk) }
                        NavigationLink { RemindersView() } label: { LinkRow(icon: "bell.fill", title: "Reminders", value: reminders) }
                        Button { isEditing = true } label: { LinkRow(icon: "tag.fill", title: "On the tag", value: loves) }
                        Button { cover = .sharing } label: { LinkRow(icon: "square.and.arrow.up", title: "Share \(model.dogName)") }
                    }
                    .buttonStyle(.row)
                    Rows {
                        NavigationLink { PawCheckView() } label: { LinkRow(icon: "sun.max.fill", title: "Paw check", detail: "Is the ground too hot?") }
                        NavigationLink { FirstHelloView() } label: { LinkRow(icon: "hands.clap.fill", title: "First hellos", detail: "How to introduce two dogs") }
                        NavigationLink { SafetyView() } label: { LinkRow(icon: "checkmark.shield.fill", title: "Safety", detail: wag.isQuiet ? "You're quiet" : "Who sees what, and how it works") }
                    }
                    .buttonStyle(.row)
                }
            }
        }
        .fullScreenCover(item: $cover) { cover in
            switch cover {
            case .drawing: if let dog = wag.dog { RedrawView(draft: dog) }
            case .dressing: DressUpView()
            case .sharing: ShareDogView()
            }
        }
        .sheet(isPresented: $isEditing) { EditFactsSheet() }
    }

    private var lastWalk: String {
        guard let walk = wag.walks.first else { return "The first one goes here" }
        return "\(walk.day.dayWord(model.now).asOpening) at \(walk.park)"
    }

    private var reminders: String { Self.times(wag.reminders) }
    static func times(_ reminders: Reminders) -> String {
        guard reminders.isOn else { return "Off" }
        return [reminders.morning, reminders.evening].compactMap(\.self).map(\.clockTime).joined(separator: " and ")
    }

    private var loves: String {
        guard let plays = wag.dog?.plays, let first = DogTag.Play.allCases.first(where: plays.contains) else { return "Say more" }
        return "Loves \(first.loved)"
    }
}

private struct RedrawView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var draft: DogTag

    var body: some View {
        MakerView(look: $draft.look, breed: $draft.breed, title: "Redraw \(draft.name)", done: "Done") {
            model.change {
                $0.dog?.look = draft.look
                $0.dog?.breed = draft.breed
            }
            dismiss()
        }
        .closable { dismiss() }
    }
}

struct EditFactsSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var tag: DogTag?

    var body: some View {
        Page(title: "On the tag") {
            if let dog = tag ?? model.wag.dog {
                FactsForm(tag: Binding(get: { tag ?? dog }, set: { tag = $0 }), asksAboutShots: true)
            }
        } footer: {
            Button("Save") {
                if let clean = tag?.cleaned() { model.change { $0.dog = clean } }
                dismiss()
            }
            .buttonStyle(.pill)
            .disabled(tag.map { NameFilter.check($0.name) != .ok } ?? false)
        }
        .closable { dismiss() }
    }
}
