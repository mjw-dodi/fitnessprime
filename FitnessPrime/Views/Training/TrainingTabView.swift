import SwiftUI
import HealthKit

struct TrainingTabView: View {
    @StateObject private var marathonVM = MarathonViewModel()
    @EnvironmentObject var viewModel: AppViewModel
    @StateObject private var healthKit = HealthKitManager.shared
    @State private var showSetupSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    WeekPlanCard(
                        plan: WeeklyPlanner.plan(marathon: marathonVM.plan),
                        marathonDays: marathonVM.plan?.trainingDays ?? []
                    )

                    if marathonVM.plan == nil {
                        // No plan yet — prompt to generate
                        SetupCard(action: { showSetupSheet = true })
                    } else if marathonVM.isRaceOver, let race = marathonVM.plan?.race {
                        RaceCompleteCard(race: race, action: { showSetupSheet = true })
                    } else if let start = marathonVM.upcomingStartDate, let race = marathonVM.plan?.race {
                        PlanNotStartedCard(startDate: start)
                        RaceCountdownCard(race: race)
                    } else {
                        // Today's run
                        if let today = marathonVM.todaysDay {
                            TodayRunCard(day: today, viewModel: marathonVM)
                        }

                        // This week
                        WeekCalendarCard(days: marathonVM.currentWeekDays)

                        // Adherence
                        AdherenceCard(adherence: marathonVM.weeklyAdherence, days: marathonVM.currentWeekDays)

                        // Race countdown
                        if let race = marathonVM.plan?.race {
                            RaceCountdownCard(race: race)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Training")
            .toolbar {
                if marathonVM.plan != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showSetupSheet = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                }
            }
            .task {
                // Try to auto-match today's run from Apple Health
                await healthKit.fetchExternalWorkouts(days: 7)
                marathonVM.autoMatchTodayFromHealthKit(workouts: healthKit.recentExternalWorkouts)
            }
            .refreshable {
                await healthKit.fetchExternalWorkouts(days: 7)
                marathonVM.autoMatchTodayFromHealthKit(workouts: healthKit.recentExternalWorkouts)
            }
            .sheet(isPresented: $showSetupSheet) {
                MarathonSetupSheet(viewModel: marathonVM)
            }
        }
    }
}
