import SwiftUI
import UIKit

// MARK: - Tempo Preset

enum TempoPreset: String, CaseIterable, Identifiable {
    case controlled = "3-1-1"
    case standard = "2-0-1"
    case power = "1-0-1"
    case free = "Free"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .controlled: return "3-1-1 Controlled"
        case .standard: return "2-0-1 Standard"
        case .power: return "1-0-1 Crisp"
        case .free: return "Free Pace"
        }
    }

    /// Eccentric (lower), isometric pause, concentric (drive up) in seconds.
    var phases: [(name: String, seconds: Double, color: Color)] {
        switch self {
        case .controlled:
            return [("Lower", 3.0, AppTheme.primaryNavy), ("Pause", 1.0, AppTheme.accentAmber), ("Drive Up", 1.0, AppTheme.success)]
        case .standard:
            return [("Lower", 2.0, AppTheme.primaryNavy), ("Drive Up", 1.0, AppTheme.success)]
        case .power:
            return [("Lower", 1.0, AppTheme.primaryNavy), ("Drive Up", 1.0, AppTheme.success)]
        case .free:
            return []
        }
    }

    var cycleSeconds: Double {
        phases.reduce(0) { $0 + $1.seconds }
    }
}

// MARK: - Calibrex-Style Set Pacer & TUT Bar

/// Live set timer, tempo pacer, and Time-Under-Tension (TUT) tracker inside `SetLogCard`.
/// Gives lifters Calibrex-style rep pacing and set-quality metrics even without a sensor.
struct TempoPacerView: View {
    let setNumber: Int
    let targetReps: Int
    let onFinishSet: (_ reps: Int, _ tutSeconds: Int, _ avgTempo: Double?) -> Void

    @State private var preset: TempoPreset = .controlled
    @State private var isRunning = false
    @State private var startedAt: Date?
    @State private var reps = 0
    @State private var lastPhaseIndex = -1
    @State private var lastCompletedCycle = 0

    private let hapticLight = UIImpactFeedbackGenerator(style: .light)
    private let hapticMedium = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Set \(setNumber) Pacer", systemImage: "metronome.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.primaryNavy)
                Spacer()
                if !isRunning {
                    Menu {
                        ForEach(TempoPreset.allCases) { option in
                            Button(option.label) { preset = option }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(preset.label)
                            Image(systemName: "chevron.up.chevron.down")
                        }
                        .font(.caption2.weight(.medium))
                        .foregroundColor(AppTheme.primaryNavy)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.surfaceLight)
                        .cornerRadius(6)
                    }
                }
            }

            if isRunning, let start = startedAt {
                TimelineView(.periodic(from: start, by: 0.1)) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(start))
                    activePacerBody(elapsed: elapsed)
                }
            } else {
                HStack {
                    Text(preset == .free
                         ? "Tracks Time Under Tension & rep pace."
                         : "Guides \(preset.rawValue) eccentric-pause-lift with haptics.")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    Button {
                        startSet()
                    } label: {
                        Label("Start Set", systemImage: "play.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(AppTheme.primaryNavy)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .background(AppTheme.surfaceLight.opacity(0.75))
        .cornerRadius(10)
    }

    @ViewBuilder
    private func activePacerBody(elapsed: TimeInterval) -> some View {
        let tut = Int(elapsed)
        let phaseInfo = currentPhase(at: elapsed)

        VStack(spacing: 8) {
            if let phaseInfo {
                HStack {
                    Text(phaseInfo.name.uppercased())
                        .font(.caption.weight(.bold))
                        .foregroundColor(phaseInfo.color)
                    Spacer()
                    Text("\(phaseInfo.remainingText)")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundColor(AppTheme.textSecondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.gray.opacity(0.18))
                        Capsule()
                            .fill(phaseInfo.color)
                            .frame(width: max(6, geo.size.width * phaseInfo.progress))
                    }
                }
                .frame(height: 8)
                .onChange(of: phaseInfo.index) { _, _ in
                    hapticLight.impactOccurred()
                }
                .onChange(of: phaseInfo.completedCycles) { _, newCycles in
                    if newCycles > lastCompletedCycle {
                        lastCompletedCycle = newCycles
                        reps = newCycles
                        hapticMedium.impactOccurred()
                    }
                }
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("REPS")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                    HStack(spacing: 6) {
                        Text("\(reps)")
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.textPrimary)
                        Text("/ \(targetReps)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 2) {
                    Text("TUT")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                    Text("\(tut)s")
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundColor(AppTheme.primaryNavy)
                }

                Spacer()

                if preset == .free {
                    Button {
                        reps += 1
                        hapticLight.impactOccurred()
                    } label: {
                        Text("+1 Rep")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.primaryNavy)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    if reps > 0 {
                        finishSet(elapsed: elapsed)
                    } else {
                        cancelSet()
                    }
                } label: {
                    Label(reps > 0 ? "Done" : "Cancel", systemImage: reps > 0 ? "checkmark" : "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(reps > 0 ? AppTheme.success : AppTheme.textSecondary)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private struct PhaseInfo {
        let index: Int
        let name: String
        let color: Color
        let progress: Double
        let remainingText: String
        let completedCycles: Int
    }

    private func currentPhase(at elapsed: TimeInterval) -> PhaseInfo? {
        let phases = preset.phases
        let cycle = preset.cycleSeconds
        guard !phases.isEmpty, cycle > 0 else { return nil }

        let completedCycles = Int(elapsed / cycle)
        let inCycle = elapsed.truncatingRemainder(dividingBy: cycle)
        var cursor: Double = 0
        for (idx, phase) in phases.enumerated() {
            if inCycle < cursor + phase.seconds || idx == phases.count - 1 {
                let phaseElapsed = max(0, inCycle - cursor)
                let progress = min(1, phaseElapsed / max(0.1, phase.seconds))
                let remaining = max(0, phase.seconds - phaseElapsed)
                return PhaseInfo(
                    index: completedCycles * phases.count + idx,
                    name: phase.name,
                    color: phase.color,
                    progress: progress,
                    remainingText: String(format: "%.1fs", remaining),
                    completedCycles: completedCycles
                )
            }
            cursor += phase.seconds
        }
        return nil
    }

    private func startSet() {
        hapticLight.prepare()
        hapticMedium.prepare()
        reps = 0
        lastPhaseIndex = -1
        lastCompletedCycle = 0
        startedAt = Date()
        isRunning = true
    }

    private func cancelSet() {
        isRunning = false
        startedAt = nil
        reps = 0
        lastPhaseIndex = -1
        lastCompletedCycle = 0
    }

    private func finishSet(elapsed: TimeInterval) {
        guard reps > 0 else {
            cancelSet()
            return
        }
        let tut = max(1, Int(elapsed.rounded()))
        let finalReps = reps
        let avgTempo = ((Double(tut) / Double(finalReps)) * 10).rounded() / 10
        isRunning = false
        startedAt = nil
        onFinishSet(finalReps, tut, avgTempo)
    }
}
