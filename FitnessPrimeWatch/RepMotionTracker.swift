import Foundation
import CoreMotion
import WatchKit

/// Calibrex-inspired wrist IMU rep counter and velocity-loss tracker for Apple Watch.
/// Projects CoreMotion userAcceleration onto the gravity axis at 50 Hz to detect
/// concentric/eccentric rep cycles, rep tempo, and velocity drop (fatigue / estimated RIR).
@MainActor
final class RepMotionTracker: ObservableObject {
    @Published private(set) var isTracking = false
    @Published private(set) var repCount = 0
    @Published private(set) var timeUnderTension = 0
    @Published private(set) var averageTempoSeconds: Double?
    @Published private(set) var velocityLossPercent: Int?
    @Published private(set) var estimatedRIR: Int?

    private let motion = CMMotionManager()
    private let queue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.fitnessprime.watch.repmotion"
        q.maxConcurrentOperationCount = 1
        return q
    }()

    // Signal state (accessed only on `queue` while active)
    private var filteredAccel: Double = 0
    private var verticalVelocity: Double = 0
    private var currentRepPeakVelocity: Double = 0
    private var inConcentricPhase = false
    private var lastRepTimestamp: TimeInterval = 0
    private var setStartTimestamp: TimeInterval = 0
    private var repPeakVelocities: [Double] = []
    private var repDurations: [Double] = []
    private var tutTimer: Timer?

    private let sampleHz: Double = 50.0
    private let concentricThresholdG: Double = 0.16
    private let returnThresholdG: Double = -0.08
    private let minRepSeconds: Double = 0.85

    var isAvailable: Bool { motion.isDeviceMotionAvailable }

    func start() {
        guard !isTracking, motion.isDeviceMotionAvailable else { return }
        resetState()
        isTracking = true
        setStartTimestamp = Date().timeIntervalSince1970
        lastRepTimestamp = setStartTimestamp

        tutTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isTracking else { return }
                self.timeUnderTension = max(0, Int(Date().timeIntervalSince1970 - self.setStartTimestamp))
            }
        }

        motion.deviceMotionUpdateInterval = 1.0 / sampleHz
        motion.startDeviceMotionUpdates(to: queue) { [weak self] data, _ in
            guard let self, let data else { return }
            self.processSample(data)
        }
    }

    func stop() {
        guard isTracking else { return }
        motion.stopDeviceMotionUpdates()
        tutTimer?.invalidate()
        tutTimer = nil
        isTracking = false
        if setStartTimestamp > 0 {
            timeUnderTension = max(1, Int(Date().timeIntervalSince1970 - setStartTimestamp))
        }
    }

    func reset() {
        stop()
        resetState()
    }

    private func resetState() {
        repCount = 0
        timeUnderTension = 0
        averageTempoSeconds = nil
        velocityLossPercent = nil
        estimatedRIR = nil
        filteredAccel = 0
        verticalVelocity = 0
        currentRepPeakVelocity = 0
        inConcentricPhase = false
        lastRepTimestamp = 0
        setStartTimestamp = 0
        repPeakVelocities = []
        repDurations = []
    }

    private nonisolated func processSample(_ data: CMDeviceMotion) {
        let ua = data.userAcceleration
        let g = data.gravity
        // Gravity points downward (-z when wrist flat); projecting onto -g gives upward acceleration in G's.
        let upwardG = -(ua.x * g.x + ua.y * g.y + ua.z * g.z)
        let dt = 1.0 / sampleHz

        Task { @MainActor in
            guard self.isTracking else { return }
            // Exponential low-pass filter to reject high-frequency jitter
            self.filteredAccel = 0.25 * upwardG + 0.75 * self.filteredAccel

            // Leaky vertical velocity integration (m/s) for relative peak velocity per rep
            self.verticalVelocity = self.verticalVelocity * 0.96 + (self.filteredAccel * 9.81) * dt
            if self.verticalVelocity > self.currentRepPeakVelocity {
                self.currentRepPeakVelocity = self.verticalVelocity
            }

            let now = Date().timeIntervalSince1970

            if !self.inConcentricPhase && self.filteredAccel > self.concentricThresholdG {
                self.inConcentricPhase = true
            } else if self.inConcentricPhase && self.filteredAccel < self.returnThresholdG {
                let elapsed = now - self.lastRepTimestamp
                if elapsed >= self.minRepSeconds {
                    self.recordRep(duration: elapsed, peakVelocity: max(0.05, self.currentRepPeakVelocity), at: now)
                }
                self.inConcentricPhase = false
                self.currentRepPeakVelocity = 0
            }
        }
    }

    private func recordRep(duration: Double, peakVelocity: Double, at timestamp: TimeInterval) {
        lastRepTimestamp = timestamp
        repCount += 1
        repDurations.append(duration)
        repPeakVelocities.append(peakVelocity)

        let avgTempo = repDurations.reduce(0, +) / Double(repDurations.count)
        averageTempoSeconds = (avgTempo * 10).rounded() / 10

        // Velocity loss % compares the fastest rep (typically rep 1-3) against the latest rep(s)
        if repPeakVelocities.count >= 3, let best = repPeakVelocities.max(), best > 0 {
            let tail = repPeakVelocities.suffix(2)
            let recentAvg = tail.reduce(0, +) / Double(tail.count)
            let loss = Int(max(0, min(100, ((best - recentAvg) / best * 100).rounded())))
            velocityLossPercent = loss
            estimatedRIR = Self.estimateRIR(fromVelocityLoss: loss)
        }

        WKInterfaceDevice.current().play(.click)
    }

    /// Standard VBT heuristic mapping set velocity loss % to approximate Reps in Reserve.
    static func estimateRIR(fromVelocityLoss loss: Int) -> Int {
        switch loss {
        case ..<10: return 4
        case 10..<20: return 2
        case 20..<30: return 1
        default: return 0
        }
    }
}
