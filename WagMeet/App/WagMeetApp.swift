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

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase
    @State private var tab = Tab.park

    enum Tab: String { case park, pack, me, sniff }

    var body: some View {
        @Bindable var model = model
        Group {
            if model.isLocked {
                Tone.paper.ignoresSafeArea()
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
        .alert("New phone, new nose", isPresented: $model.needsNewSniffs) {
            Button("Got it") {}
        } message: { Text("Your pack is all here. To share walks again, sniff your friends next time you see them.") }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            SwiftUI.Tab("Park", systemImage: "tree.fill", value: Tab.park) { ParkView { tab = .sniff } }
            SwiftUI.Tab("Pack", systemImage: "pawprint.fill", value: Tab.pack) { PackView { tab = .sniff } }
            SwiftUI.Tab(model.dogName, systemImage: "dog.fill", value: Tab.me) { MeView() }
            SwiftUI.Tab("Sniff", systemImage: "nose.fill", value: Tab.sniff, role: .search) { SniffView { tab = .pack } }
        }
        #if DEBUG
        .onAppear { if let start = Demo.tab { tab = start } }
        #endif
    }
}
