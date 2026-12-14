import Foundation
import HealthKit

/// Records the session on the watch, so Apple Health gets heart rate and
/// calories measured at the wrist instead of an estimate from the iPhone.
@MainActor
final class WorkoutRecorder: NSObject, ObservableObject {
    @Published private(set) var heartRate: Double?
    @Published private(set) var activeEnergy: Double?
    @Published private(set) var isRunning = false

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var isStarting = false

    func start() {
        guard !isRunning, !isStarting, HKHealthStore.isHealthDataAvailable() else { return }
        isStarting = true
        Task {
            defer { isStarting = false }
            do {
                try await store.requestAuthorization(
                    toShare: [HKObjectType.workoutType()],
                    read: [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)])

                let configuration = HKWorkoutConfiguration()
                configuration.activityType = .traditionalStrengthTraining
                configuration.locationType = .indoor

                let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
                let builder = session.associatedWorkoutBuilder()
                builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
                builder.delegate = self
                self.session = session
                self.builder = builder

                let now = Date()
                session.startActivity(with: now)
                try await builder.beginCollection(at: now)
                isRunning = true
                WatchModel.shared.send(.recordingStarted)
            } catch {
                // No permission or no sensor: the workout still shows, without heart rate.
                session = nil
                builder = nil
            }
        }
    }

    /// `save` is false when the workout was abandoned on the iPhone.
    func end(save: Bool) {
        guard let session, let builder else { return }
        self.session = nil
        self.builder = nil
        isRunning = false
        heartRate = nil
        activeEnergy = nil
        Task {
            session.end()
            let now = Date()
            do {
                try await builder.endCollection(at: now)
                if save {
                    _ = try await builder.finishWorkout()
                } else {
                    builder.discardWorkout()
                }
            } catch {
                builder.discardWorkout()
            }
            WatchModel.shared.send(.recordingEnded)
        }
    }
}

extension WorkoutRecorder: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) { }

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let beats = workoutBuilder.statistics(for: HKQuantityType(.heartRate))?
            .mostRecentQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        let energy = workoutBuilder.statistics(for: HKQuantityType(.activeEnergyBurned))?
            .sumQuantity()?.doubleValue(for: .kilocalorie())
        Task { @MainActor in
            if let beats { self.heartRate = beats }
            if let energy { self.activeEnergy = energy }
        }
    }
}
