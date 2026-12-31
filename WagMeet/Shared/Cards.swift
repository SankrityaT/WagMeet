import CoreTransferable
import DogKit
import SwiftUI
import UniformTypeIdentifiers

/// A picture to send. What you see on it is all there is: no tag to scan, no park, no date.
nonisolated struct DogCard: Transferable {
    let png: Data
    let preview: Image

    @MainActor init?(_ art: CardArt) {
        let renderer = ImageRenderer(content: art)
        renderer.scale = 4
        guard let picture = renderer.uiImage, let png = picture.pngData() else { return nil }
        self.png = png
        preview = Image(uiImage: picture)
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.png }.suggestedFileName("My dog.png")
    }
}

/// Your dog on a coloured card, with a few words, and whatever it has just brought home.
struct CardArt: View {
    let tag: DogTag
    let words: String
    var under: String?
    var find: Find?
    let colour: RGB

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(colour)
            DogView(tag.look, pose: .portrait, mood: .happy, ribbon: tag.space == .needsSpace, wearing: tag.wearing, frozen: true)
                .frame(width: find == nil ? 236 : 204)
                .offset(x: find == nil ? 0 : -42, y: 8)
            if let find { FindView(find.id).frame(width: 124, height: 124).rotationEffect(.degrees(8)).offset(x: 78, y: -26) }
            VStack(spacing: 2) {
                Text(words).font(.custom("Figtree-ExtraBold", fixedSize: 36)).tracking(-0.8).lineLimit(1).minimumScaleFactor(0.5)
                if let under { Text(under).font(.custom("Figtree-Bold", fixedSize: 17)).lineLimit(1).minimumScaleFactor(0.6) }
            }
            .foregroundStyle(Tone.onBall)
            .padding(.horizontal, 20)
            .padding(.top, 26)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(width: 300, height: 380)
        .clipped()
    }
}

/// "Look what Luna brought home."
struct ShareFind: View {
    let find: Find
    @Environment(AppModel.self) private var model
    @State private var card: DogCard?

    var body: some View {
        if let card {
            ShareLink(item: card, preview: SharePreview(find.name, image: card.preview)) { Label("Share", systemImage: "square.and.arrow.up") }
        } else {
            Button("Share", systemImage: "square.and.arrow.up") {}
                .disabled(true)
                .task {
                    guard let dog = model.wag.dog else { return }
                    card = DogCard(CardArt(tag: dog, words: find.name, under: "brought home by \(dog.name)", find: find, colour: RGB(find.isRare ? 0xDDF03F : 0xAEE1EE)))
                }
        }
    }
}
