import SwiftUI
import WatchKit
import HealthKit

@main
struct FitnessPrimeWatchApp: App {
    @WKApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var model = WatchModel.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.recorder)
        }
    }
}

final class AppDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        WatchModel.shared.activate()
    }

    func applicationDidBecomeActive() {
        WatchModel.shared.refresh()
    }

    /// The iPhone opens this app when a workout starts there.
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        Task { @MainActor in
            WatchModel.shared.recorder.start()
            WatchModel.shared.refresh()
        }
    }
}
