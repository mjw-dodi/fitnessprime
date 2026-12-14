import Foundation
import Combine
import HealthKit
import WatchConnectivity

/// Keeps the Apple Watch app in step with the workout on the iPhone, and
/// carries out what is tapped on the watch.
@MainActor
final class WatchBridge: NSObject {
    static let shared = WatchBridge()

    private weak var viewModel: AppViewModel?
    private var changes: AnyCancellable?
    private var lastSent: WatchWorkoutState?
    private var endedCompleted = false
    /// True while the watch is recording the session to Apple Health itself.
    private(set) var watchIsRecording = false

    func attach(_ viewModel: AppViewModel) {
        self.viewModel = viewModel
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()

        changes = viewModel.objectWillChange
            .merge(with: ExerciseLogStore.shared.objectWillChange)
            .debounce(for: .milliseconds(120), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.push() }
    }

    /// Called when a workout ends, before it is cleared. Returns whether the
    /// watch recorded it (so the iPhone should not save a second copy to Health).
    @discardableResult
    func workoutEnded(completed: Bool) -> Bool {
        endedCompleted = completed
        let recorded = watchIsRecording
        watchIsRecording = false
        return recorded
    }

    // MARK: State

    private func currentState() -> WatchWorkoutState {
        var state = WatchWorkoutState()
        state.endedCompleted = endedCompleted
        guard let viewModel, let workout = viewModel.currentWorkout else { return state }
        let all = workout.allExercises
        let index = viewModel.activeExerciseIndex
        guard all.indices.contains(index) else { return state }

        let first = all[index]
        var shown = [first]
        if let partner = viewModel.supersetPartner(of: first) { shown.append(partner) }

        state.active = true
        state.step = index + 1
        state.stepCount = all.count
        if index < workout.warmup.count {
            state.phase = "Warm-up"
        } else if index < workout.warmup.count + workout.exercises.count {
            state.phase = shown.count == 2 ? "Superset" : "Main"
        } else {
            state.phase = "Cool-down"
        }
        state.isLastStep = viewModel.isOnLastStep
        state.restEndsAt = viewModel.isResting ? viewModel.restEndsAt : nil
        state.exercises = shown.map { exercise in
            WatchExercise(
                id: exercise.id,
                name: exercise.name,
                detail: exercise.durationSeconds.map { "\($0) seconds" } ?? "\(exercise.sets) × \(exercise.reps)",
                cue: exercise.isLoggable ? QuickCues.cue(for: exercise.id) : "",
                loggable: exercise.isLoggable,
                usesWeight: exercise.usesWeight,
                sets: exercise.isLoggable
                    ? ExerciseLogStore.shared.sets(for: exercise).map {
                        WatchSet(
                            weight: $0.weight,
                            reps: $0.reps,
                            done: $0.done,
                            rir: $0.rir,
                            tempoSeconds: $0.tempoSeconds,
                            velocityLossPercent: $0.velocityLossPercent,
                            timeUnderTension: $0.timeUnderTension
                        )
                    } : [],
                restAfterSet: viewModel.restAfterSet(of: exercise))
        }
        return state
    }

    private func push() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        let state = currentState()
        guard state != lastSent else { return }
        let startedNow = state.active && lastSent?.active != true
        lastSent = state

        try? session.updateApplicationContext(state.encoded)
        if session.isReachable {
            session.sendMessage(state.encoded, replyHandler: nil, errorHandler: nil)
        }
        if startedNow { openWatchApp() }
    }

    /// Brings the watch app to the front and starts its heart-rate recording.
    private func openWatchApp() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        HKHealthStore().startWatchApp(with: configuration) { _, _ in }
    }

    // MARK: Commands from the watch

    private func handle(_ message: [String: Any]) -> [String: Any] {
        if let viewModel, let raw = message[WatchCommand.key] as? String, let command = WatchCommand(rawValue: raw) {
            let exerciseId = message["exercise"] as? String
            let setIndex = message["set"] as? Int
            switch command {
            case .requestState:
                break
            case .setDone:
                if let exerciseId, let setIndex {
                    viewModel.completeSet(
                        exerciseId: exerciseId,
                        index: setIndex,
                        weight: message["weight"] as? Double,
                        reps: message["reps"] as? Int,
                        tempoSeconds: message["tempoSeconds"] as? Double,
                        velocityLossPercent: message["velocityLossPercent"] as? Int,
                        timeUnderTension: message["timeUnderTension"] as? Int,
                        estimatedRIR: message["estimatedRIR"] as? Int
                    )
                }
            case .reserve:
                if let exerciseId, let setIndex, let rir = message["rir"] as? Int,
                   let exercise = viewModel.currentWorkout?.exercises.first(where: { $0.id == exerciseId }) {
                    let sets = ExerciseLogStore.shared.sets(for: exercise)
                    if sets.indices.contains(setIndex) {
                        ExerciseLogStore.shared.setReserve(rir, exerciseId: exerciseId, setId: sets[setIndex].id)
                    }
                }
            case .skipRest:
                viewModel.skipRest()
            case .next:
                if viewModel.currentWorkout != nil, !viewModel.isOnLastStep { viewModel.nextExercise() }
            case .previous:
                if viewModel.currentWorkout != nil { viewModel.previousExercise() }
            case .finish:
                if viewModel.currentWorkout != nil { viewModel.completeWorkout(effort: message["effort"] as? Int) }
            case .recordingStarted:
                watchIsRecording = viewModel.currentWorkout != nil
            case .recordingEnded:
                watchIsRecording = false
            }
        }
        let state = currentState()
        lastSent = state
        return state.encoded
    }
}

extension WatchBridge: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.push() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) { }

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.lastSent = nil
            self.push()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        Task { @MainActor in replyHandler(self.handle(message)) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in _ = self.handle(message) }
    }

    /// Taps made while the iPhone was out of reach arrive here later.
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        Task { @MainActor in
            _ = self.handle(userInfo)
            self.push()
        }
    }
}
