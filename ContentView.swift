import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        ZStack {
            switch viewModel.currentView {
            case .onboarding:
                OnboardingView()
                    .transition(.opacity)
            case .dashboard:
                MainTabView()
                    .transition(.opacity)
            case .workout:
                WorkoutActiveView()
                    .transition(.move(edge: .trailing))
            }
            
            // Achievement Unlock Popup
            if viewModel.showAchievementUnlock, let achievement = viewModel.unlockedAchievement {
                AchievementUnlockView(achievement: achievement)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(100)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.currentView)
        .animation(.spring(), value: viewModel.showAchievementUnlock)
    }
}

// MARK: - Main Tab View (Updated with Readiness Dashboard)
struct MainTabView: View {
    @EnvironmentObject var viewModel: AppViewModel
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Content
            Group {
                switch viewModel.selectedTab {
                case 0:
                    ReadinessDashboardView() // Smart readiness-based dashboard
                case 1:
                    TrainingTabView()
                        .environmentObject(viewModel)
                case 2:
                    NutritionView()
                case 3:
                    ProgressView()
                case 4:
                    BadgesView()
                case 5:
                    SettingsView()
                default:
                    ReadinessDashboardView()
                }
            }
            
            // Custom Tab Bar
            CustomTabBar(selectedTab: $viewModel.selectedTab)
        }
    }
}

// MARK: - Achievement Unlock View
struct AchievementUnlockView: View {
    let achievement: Achievement
    
    var body: some View {
        VStack(spacing: 16) {
            Text("🎉 Achievement Unlocked!")
                .font(.headline)
                .foregroundColor(.white)
            
            Text(achievement.icon)
                .font(.system(size: 48))
            
            Text(achievement.name)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(achievement.description)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            if achievement.xpReward > 0 {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(AppTheme.accentAmber)
                    Text("+\(achievement.xpReward) XP")
                        .font(.headline)
                        .foregroundColor(AppTheme.accentAmber)
                }
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge)
                .fill(AppTheme.primaryGradient)
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        )
        .padding(.horizontal, 40)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppViewModel())
}
