import SwiftUI

@main
struct CosmoDinerApp: App {
    @StateObject private var model = GameModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .background, .inactive:
                model.save()
            case .active:
                model.applyOfflineEarnings()
            @unknown default:
                break
            }
        }
    }
}
