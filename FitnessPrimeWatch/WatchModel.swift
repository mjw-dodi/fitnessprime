import Foundation
import WatchConnectivity
import WatchKit

/// Holds what the iPhone last said about the workout, and sends taps back to it.
@MainActor
final class WatchModel: NSObject, ObservableObject {
    static let shared = WatchModel()

    @Published private(set) var state = WatchWorkoutState()
    @Published private(set) var phoneReachable = false
    /// The set ticked off most recently, for the "reps left" question.
    @Published private(set) var lastDone: (exerciseId: String, set: Int)?

    let recorder = WorkoutRecorder()
    private var restHaptic: Task<Void, Never>?

    func activate() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "fpSampleWatch") {
            state = Self.sample(resting: UserDefaults.standard.bool(forKey: "fpSampleRest"))
            if state.restEndsAt != nil { lastDone = ("a", 0) }
            return
        }
        #endif
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "fpAutoTap") { runAutoTap() }
        #endif
    }

    #if DEBUG
    /// Simulator check of the round trip: steps to the first loggable exercise,
    /// ticks a set with changed numbers and answers the reps-left question.
    private func runAutoTap() {
        Task {
            func pause(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }
            await pause(4)
            for _ in 0..<8 where state.active && state.exercises.first?.loggable != true {
                next()
                await pause(2)
                skipRest()
                await pause(1.5)
            }
            if let exercise = state.exercises.first(where: \.loggable) {
                markDone(exercise: exercise, set: 0, weight: exercise.sets[0].weight + 5, reps: 7)
                await pause(2)
                setReserve(2)
            }
        }
    }
    #endif

    func refresh() {
        send(.requestState)
    }

    // MARK: Actions

    func markDone(
        exercise: WatchExercise,
        set index: Int,
        weight: Double,
        reps: Int,
        tempoSeconds: Double? = nil,
        velocityLossPercent: Int? = nil,
        timeUnderTension: Int? = nil,
        estimatedRIR: Int? = nil
    ) {
        // Shown at once here; the iPhone's reply then confirms it.
        if let position = state.exercises.firstIndex(where: { $0.id == exercise.id }),
           state.exercises[position].sets.indices.contains(index) {
            state.exercises[position].sets[index].weight = weight
            state.exercises[position].sets[index].reps = reps
            state.exercises[position].sets[index].tempoSeconds = tempoSeconds
            state.exercises[position].sets[index].velocityLossPercent = velocityLossPercent
            state.exercises[position].sets[index].timeUnderTension = timeUnderTension
            if let estimatedRIR, state.exercises[position].sets[index].rir == nil {
                state.exercises[position].sets[index].rir = estimatedRIR
            }
            state.exercises[position].sets[index].done = true
            if index < exercise.sets.count - 1, exercise.restAfterSet > 0 {
                state.restEndsAt = Date().addingTimeInterval(Double(exercise.restAfterSet))
                scheduleRestHaptic()
            }
        }
        lastDone = (exercise.id, index)
        WKInterfaceDevice.current().play(.success)
        var payload: [String: Any] = ["exercise": exercise.id, "set": index, "weight": weight, "reps": reps]
        if let tempoSeconds { payload["tempoSeconds"] = tempoSeconds }
        if let velocityLossPercent { payload["velocityLossPercent"] = velocityLossPercent }
        if let timeUnderTension { payload["timeUnderTension"] = timeUnderTension }
        if let estimatedRIR { payload["estimatedRIR"] = estimatedRIR }
        send(.setDone, payload)
    }

    func setReserve(_ rir: Int) {
        guard let last = lastDone else { return }
        if let position = state.exercises.firstIndex(where: { $0.id == last.exerciseId }),
           state.exercises[position].sets.indices.contains(last.set) {
            state.exercises[position].sets[last.set].rir = rir
        }
        WKInterfaceDevice.current().play(.click)
        send(.reserve, ["exercise": last.exerciseId, "set": last.set, "rir": rir])
    }

    /// The answer already given for the last set, if any.
    var lastDoneReserve: Int? {
        guard let last = lastDone,
              let exercise = state.exercises.first(where: { $0.id == last.exerciseId }),
              exercise.sets.indices.contains(last.set) else { return nil }
        return exercise.sets[last.set].rir
    }

    func skipRest() {
        state.restEndsAt = nil
        restHaptic?.cancel()
        send(.skipRest)
    }

    func next() {
        lastDone = nil
        send(.next)
    }

    func previous() {
        lastDone = nil
        send(.previous)
    }

    func finish(effort: Int?) {
        var payload: [String: Any] = [:]
        if let effort { payload["effort"] = effort }
        send(.finish, payload)
    }

    // MARK: Messages

    func send(_ command: WatchCommand, _ payload: [String: Any] = [:]) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        var message = payload
        message[WatchCommand.key] = command.rawValue

        if session.isReachable {
            session.sendMessage(message, replyHandler: { reply in
                let fresh = WatchWorkoutState.decode(reply)
                Task { @MainActor in
                    if let fresh { self.apply(fresh) }
                }
            }, errorHandler: { _ in
                // Kept in a queue and delivered when the iPhone app next runs.
                if command != .requestState { session.transferUserInfo(message) }
            })
        } else if command != .requestState {
            session.transferUserInfo(message)
        }
    }

    private func apply(_ fresh: WatchWorkoutState) {
        let wasActive = state.active
        let shownBefore = state.exercises.map(\.id)
        state = fresh
        if fresh.exercises.map(\.id) != shownBefore { lastDone = nil }

        if fresh.active, !wasActive {
            recorder.start()
        } else if !fresh.active, wasActive || recorder.isRunning {
            lastDone = nil
            recorder.end(save: fresh.endedCompleted)
        }
        scheduleRestHaptic()
    }

    /// A tap on the wrist when the rest is over.
    private func scheduleRestHaptic() {
        restHaptic?.cancel()
        guard let end = state.restEndsAt, end > Date() else { return }
        restHaptic = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(end.timeIntervalSinceNow * 1_000_000_000))
            guard !Task.isCancelled, let self, self.state.restEndsAt == end else { return }
            WKInterfaceDevice.current().play(.notification)
            self.state.restEndsAt = nil
        }
    }

    #if DEBUG
    private static func sample(resting: Bool) -> WatchWorkoutState {
        WatchWorkoutState(
            active: true, phase: "Main Workout", step: 4, stepCount: 14,
            exercises: [
                WatchExercise(id: "a", name: "Lateral Raises", detail: "3 sets × 6-8", cue: "Slight bend in elbow.",
                              loggable: true, usesWeight: true,
                              sets: [WatchSet(weight: 25, reps: 8, done: resting), WatchSet(weight: 25, reps: 8, done: false),
                                     WatchSet(weight: 25, reps: 8, done: false)],
                              restAfterSet: 90),
            ],
            restEndsAt: resting ? Date().addingTimeInterval(75) : nil, isLastStep: false)
    }
    #endif
}

extension WatchModel: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let reachable = session.isReachable
        let context = WatchWorkoutState.decode(session.receivedApplicationContext)
        Task { @MainActor in
            self.phoneReachable = reachable
            if let context { self.apply(context) }
            self.refresh()
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            self.phoneReachable = reachable
            if reachable { self.refresh() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        let fresh = WatchWorkoutState.decode(message)
        Task { @MainActor in
            if let fresh { self.apply(fresh) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let fresh = WatchWorkoutState.decode(applicationContext)
        Task { @MainActor in
            if let fresh { self.apply(fresh) }
        }
    }
}
