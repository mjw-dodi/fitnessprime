import Foundation
import CoreMotion
import WatchKit

/// Calibrex-inspired wrist IMU rep counter and velocity-loss tracker for Apple Watch.
/// Projects CoreMotion userAcceleration in the gravity-aligned reference frame at 50 Hz
/// onto the lift's dominant axis (vertical or horizontal) to detect rep cycles, tempo,
/// and velocity drop (fatigue / estimated RIR).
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

    // Signal state (accessed on MainActor while active)
    private var verticalEnergy: Double = 0
    private var horizontalEnergy: Double = 0
    private var horizAxisX: Double = 0
    private var horizAxisY: Double = 0
    private var filteredAccel: Double = 0
    private var axisVelocity: Double = 0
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
        verticalEnergy = 0
        horizontalEnergy = 0
        horizAxisX = 0
        horizAxisY = 0
        filteredAccel = 0
        axisVelocity = 0
        currentRepPeakVelocity = 0
        inConcentricPhase = false
        lastRepTimestamp = 0
        setStartTimestamp = 0
        repPeakVelocities = []
        repDurations = []
    }

    private nonisolated func processSample(_ data: CMDeviceMotion) {
        let ua = data.userAcceleration
        let r = data.attitude.rotationMatrix
        // Transpose of attitude.rotationMatrix maps device-frame userAcceleration into the
        // fixed gravity-aligned reference frame (z = upward, x/y = horizontal plane).
        let wx = r.m11 * ua.x + r.m21 * ua.y + r.m31 * ua.z
        let wy = r.m12 * ua.x + r.m22 * ua.y + r.m32 * ua.z
        let wz = r.m13 * ua.x + r.m23 * ua.y + r.m33 * ua.z
        let dt = 1.0 / sampleHz

        Task { @MainActor in
            guard self.isTracking else { return }

            // Continuously track vertical vs. horizontal movement energy so a brief sideways
            // setup reach cannot lock out a subsequent vertical set (and vice versa).
            let horizSq = wx * wx + wy * wy
            self.verticalEnergy = 0.98 * self.verticalEnergy + 0.02 * (wz * wz)
            self.horizontalEnergy = 0.98 * self.horizontalEnergy + 0.02 * horizSq

            let horizMag = sqrt(horizSq)
            if horizMag > 0.12 {
                if hypot(self.horizAxisX, self.horizAxisY) < 1e-6 {
                    self.horizAxisX = wx
                    self.horizAxisY = wy
                } else {
                    let sign = (wx * self.horizAxisX + wy * self.horizAxisY) >= 0 ? 1.0 : -1.0
                    self.horizAxisX = 0.95 * self.horizAxisX + 0.05 * sign * wx
                    self.horizAxisY = 0.95 * self.horizAxisY + 0.05 * sign * wy
                }
            }

            let axisG: Double
            if self.verticalEnergy >= self.horizontalEnergy {
                axisG = wz
            } else {
                let axisLen = hypot(self.horizAxisX, self.horizAxisY)
                axisG = axisLen > 1e-6 ? (wx * self.horizAxisX + wy * self.horizAxisY) / axisLen : wz
            }

            // Exponential low-pass filter to reject high-frequency jitter
            self.filteredAccel = 0.25 * axisG + 0.75 * self.filteredAccel

            // Leaky axis velocity integration (m/s) for relative peak velocity per rep
            self.axisVelocity = self.axisVelocity * 0.96 + (self.filteredAccel * 9.81) * dt
            if self.axisVelocity > self.currentRepPeakVelocity {
                self.currentRepPeakVelocity = self.axisVelocity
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
