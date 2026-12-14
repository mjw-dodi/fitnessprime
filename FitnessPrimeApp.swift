import SwiftUI

@main
struct FitnessPrimeApp: App {
    @StateObject private var viewModel: AppViewModel

    init() {
        // Made here, not on first screen, so the Apple Watch gets answers
        // even when it wakes the app in the background.
        let model = AppViewModel()
        _viewModel = StateObject(wrappedValue: model)
        WatchBridge.shared.attach(model)
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .preferredColorScheme(.light)
        }
    }
}
