import SwiftUI

// MARK: - Entry Card (Badges tab)

struct CoachQuizCard: View {
    @StateObject private var store = CoachQuizStore()
    @State private var showQuiz = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "graduationcap.fill")
                    .font(.title2)
                    .foregroundColor(AppTheme.accentAmber)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Coach's Quiz")
                        .font(.headline)
                        .foregroundColor(AppTheme.primaryNavy)
                    Text("Think like a trainer: pick the best call, get feedback on every option.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if store.totalAnswered > 0 {
                Text("\(store.totalCorrect) of \(store.totalAnswered) correct · \(store.masteredIDs.count) of \(CoachQuestionBank.all.count) scenarios mastered")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button(action: { showQuiz = true }) {
                Text(store.totalAnswered == 0 ? "Start a Round" : "Another Round")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.primaryNavy)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppTheme.accentAmber)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .padding(.horizontal)
        .sheet(isPresented: $showQuiz) {
            CoachQuizView(store: store)
        }
    }
}

// MARK: - Quiz

struct CoachQuizView: View {
    @ObservedObject var store: CoachQuizStore
    @EnvironmentObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    static let xpPerCorrect = 10

    @State private var round: [CoachQuestion] = []
    @State private var index = 0
    @State private var options: [CoachOption] = []
    @State private var selected: CoachOption?
    @State private var score = 0

    private var question: CoachQuestion? {
        round.indices.contains(index) ? round[index] : nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let question {
                    questionView(question)
                } else if !round.isEmpty {
                    summaryView
                }
            }
            .background(AppTheme.surfaceLight)
            .navigationTitle(question == nil ? "Round Complete" : "Scenario \(index + 1) of \(round.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear { if round.isEmpty { startRound() } }
        }
    }

    // MARK: Question

    private func questionView(_ question: CoachQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(question.topic.rawValue, systemImage: question.topic.icon)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.accentAmber)

            Text(question.scenario)
                .font(.body)
                .foregroundColor(AppTheme.primaryNavy)

            Text(question.prompt)
                .font(.headline)
                .foregroundColor(AppTheme.primaryNavy)

            ForEach(options) { option in
                optionButton(option)
            }

            if let selected {
                feedbackView(question, selected: selected)
            }
        }
        .padding()
    }

    private func optionButton(_ option: CoachOption) -> some View {
        let answered = selected != nil
        let isChosen = selected?.id == option.id
        let tint: Color = !answered ? .clear
            : option.isBest ? .green
            : isChosen ? .red : .clear

        return Button(action: { choose(option) }) {
            HStack(alignment: .top, spacing: 10) {
                Text(option.text)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.primaryNavy)
                    .multilineTextAlignment(.leading)
                Spacer()
                if answered, option.isBest {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                } else if answered, isChosen {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.red)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(tint == .clear ? Color.gray.opacity(0.2) : tint, lineWidth: tint == .clear ? 1 : 2)
            )
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!answered)
    }

    private func feedbackView(_ question: CoachQuestion, selected: CoachOption) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selected.isBest ? "Good call. +\(Self.xpPerCorrect) XP" : "Not the best call")
                .font(.headline)
                .foregroundColor(selected.isBest ? .green : .red)

            Text(selected.feedback)
                .font(.subheadline)
                .foregroundColor(AppTheme.primaryNavy)

            if !selected.isBest, let best = options.first(where: \.isBest) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Better: \(best.text)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(best.feedback)
                        .font(.subheadline)
                }
                .foregroundColor(AppTheme.primaryNavy)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("TRAINER'S RULE")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.accentAmber)
                Text(question.principle)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.primaryNavy)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.accentAmber.opacity(0.12))
            .cornerRadius(12)

            Button(action: next) {
                Text(index + 1 < round.count ? "Next Scenario" : "See Results")
                    .font(.headline)
                    .foregroundColor(AppTheme.primaryNavy)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.accentAmber)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }
        }
    }

    // MARK: Summary

    private var summaryView: some View {
        VStack(spacing: 20) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.accentAmber)

            Text("\(score) of \(round.count)")
                .font(.system(size: 44, weight: .bold))
                .foregroundColor(AppTheme.primaryNavy)

            Text(summaryMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 10) {
                Text("Your record by topic")
                    .font(.headline)
                    .foregroundColor(AppTheme.primaryNavy)
                ForEach(CoachTopic.allCases) { topic in
                    let stats = store.stats(for: topic)
                    HStack {
                        Label(topic.rawValue, systemImage: topic.icon)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.primaryNavy)
                        Spacer()
                        Text(stats.answered == 0 ? "—" : "\(stats.correct)/\(stats.answered)")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color.white)
            .cornerRadius(16)

            Button(action: startRound) {
                Text("Another Round")
                    .font(.headline)
                    .foregroundColor(AppTheme.primaryNavy)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.accentAmber)
                    .cornerRadius(AppTheme.cornerRadiusMedium)
            }

            Text("Original questions based on widely taught strength and conditioning principles. For education only, not medical advice or a professional certification.")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var summaryMessage: String {
        if score == round.count { return "Clean sweep. You're thinking like a coach." }
        if score * 2 >= round.count { return "Solid. Missed scenarios come back in later rounds." }
        return "Good practice. The scenarios you missed will come back until they stick."
    }

    // MARK: Actions

    private func startRound() {
        round = store.nextRound()
        index = 0
        score = 0
        loadOptions()
    }

    private func loadOptions() {
        selected = nil
        options = question?.options.shuffled() ?? []
    }

    private func choose(_ option: CoachOption) {
        guard selected == nil, let question else { return }
        selected = option
        store.record(question, correct: option.isBest)
        if option.isBest {
            score += 1
            viewModel.addXP(Self.xpPerCorrect)
        }
    }

    private func next() {
        index += 1
        loadOptions()
    }
}
