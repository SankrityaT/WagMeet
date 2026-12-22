import DogKit
import SwiftUI

@main
struct WagMeetApp: App {
    @State private var model = AppModel.launch()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            Group { if Demo.hasScreen { Demo.screen(model).tint(Tone.ink) } else { RootView() } }
                .environment(model)
                .environment(\.dogsHoldStill, Demo.isStill)
            #else
            RootView().environment(model)
            #endif
        }
    }
}

/// The phone won't hand over the pack yet. Usually it is still unlocking and this is gone in a blink.
private struct LockedView: View {
    @Environment(AppModel.self) private var model
    @State private var isSlow = false

    var body: some View {
        Page(title: "") {
            Picture { DogView(Breed.named("beagle").look).padding(Space.xl) }
            Headline(title: "Can't open your pack yet", words: "Everything's still here. Unlock your \(Here.device) and try again.")
        } footer: {
            Button("Try again") { model.cameForward() }.buttonStyle(.pill)
        }
        .opacity(isSlow ? 1 : 0)
        .background(Tone.paper)
        .task {
            try? await Task.sleep(for: .seconds(1))
            withAnimation { isSlow = true }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase
    @State private var tab = Tab.park

    enum Tab: String { case park, pack, finds, me, sniff }

    var body: some View {
        @Bindable var model = model
        Group {
            if model.isLocked {
                LockedView()
            } else if model.wag.dog == nil {
                OnboardingView().transition(.opacity)
            } else {
                tabs.transition(.opacity)
            }
        }
        .tint(Tone.ink)
        .onAppear { model.cameForward() }
        .onChange(of: phase) { if phase == .active { model.cameForward() } }
        .task(id: phase) { if phase == .active { await model.keepUp() } }
        // Widgets and App Store pages can open the app at the thing they were about.
        .onOpenURL { link in if let place = link.host().flatMap(Tab.init) { tab = place } }
        .alert("New phone, new nose", isPresented: $model.needsNewSniffs) {
            Button("Got it") {}
        } message: { Text("Your pack is all here. To share walks again, sniff your friends next time you see them.") }
    }

    private var tabs: some View {
        @Bindable var model = model
        return TabView(selection: $tab) {
            SwiftUI.Tab("Park", systemImage: "tree.fill", value: Tab.park) { ParkView { tab = .sniff } }
            SwiftUI.Tab("Pack", systemImage: "pawprint.fill", value: Tab.pack) { PackView { tab = .sniff } }
            SwiftUI.Tab("Finds", systemImage: "basket.fill", value: Tab.finds) { FindsView() }
            SwiftUI.Tab(model.dogName, systemImage: "dog.fill", value: Tab.me) { MeView { tab = $0 } }
            SwiftUI.Tab("Sniff", systemImage: "nose.fill", value: Tab.sniff, role: .search) { SniffView() }
        }
        .onChange(of: tab) { Haptics.shared.tick() }
        // Above the tab bar, on whichever tab you land.
        .overlay(alignment: .bottom) { SlipBar(slip: $model.slip).padding(.horizontal, Space.page).padding(.bottom, 74) }
        #if DEBUG
        .onAppear { if let start = Demo.tab { tab = start } }
        #endif
    }
}
