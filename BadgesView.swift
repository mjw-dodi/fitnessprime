import SwiftUI

struct BadgesView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var selectedAchievement: Achievement?
    
    var unlockedCount: Int {
        viewModel.achievements.filter { $0.unlocked }.count
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    BadgesHeader(unlocked: unlockedCount, total: viewModel.achievements.count)

                    CoachQuizCard()

                    // Progress Ring
                    BadgesProgressRing(unlocked: unlockedCount, total: viewModel.achievements.count)
                    
                    // Achievements Grid
                    AchievementsGridSection(selectedAchievement: $selectedAchievement)
                    
                    Spacer(minLength: 100)
                }
                .padding(.top)
            }
            .background(AppTheme.surfaceLight)
            .navigationBarHidden(true)
            .sheet(item: $selectedAchievement) { achievement in
                AchievementDetailSheet(achievement: achievement)
            }
        }
    }
}

// MARK: - Badges Header
struct BadgesHeader: View {
    let unlocked: Int
    let total: Int
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Achievements")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("\(unlocked) of \(total) unlocked")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "trophy.fill")
                .font(.system(size: 32))
                .foregroundColor(AppTheme.accentAmber)
        }
        .padding(.horizontal)
    }
}

// MARK: - Progress Ring
struct BadgesProgressRing: View {
    let unlocked: Int
    let total: Int
    
    var progress: Double {
        guard total > 0 else { return 0 }
        return Double(unlocked) / Double(total)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                // Background Ring
                Circle()
                    .stroke(AppTheme.surfaceMedium, lineWidth: 16)
                    .frame(width: 150, height: 150)
                
                // Progress Ring
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AppTheme.accentGradient,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                
                // Center Content
                VStack(spacing: 4) {
                    Text("\(Int(progress * 100))%")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text("Complete")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            // Total XP Earned
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .foregroundColor(AppTheme.accentAmber)
                
                Text("Total XP from Achievements:")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                
                Text("\(totalXPEarned)")
                    .font(.headline)
                    .foregroundColor(AppTheme.accentAmber)
            }
        }
        .cardStyle()
        .padding(.horizontal)
    }
    
    var totalXPEarned: Int {
        // This would come from viewModel in a real implementation
        0
    }
}

// MARK: - Achievements Grid Section
struct AchievementsGridSection: View {
    @EnvironmentObject var viewModel: AppViewModel
    @Binding var selectedAchievement: Achievement?
    
    var unlockedAchievements: [Achievement] {
        viewModel.achievements.filter { $0.unlocked }
    }
    
    var lockedAchievements: [Achievement] {
        viewModel.achievements.filter { !$0.unlocked }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Unlocked Section
            if !unlockedAchievements.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Unlocked")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(unlockedAchievements) { achievement in
                            AchievementBadge(
                                achievement: achievement,
                                isUnlocked: true,
                                action: { selectedAchievement = achievement }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            // Locked Section
            if !lockedAchievements.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Locked")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(lockedAchievements) { achievement in
                            AchievementBadge(
                                achievement: achievement,
                                isUnlocked: false,
                                action: { selectedAchievement = achievement }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

struct AchievementBadge: View {
    let achievement: Achievement
    let isUnlocked: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(isUnlocked ? AppTheme.accentAmber.opacity(0.2) : AppTheme.surfaceMedium)
                        .frame(width: 70, height: 70)
                    
                    if isUnlocked {
                        Text(achievement.icon)
                            .font(.system(size: 32))
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.title2)
                            .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                    }
                }
                
                Text(achievement.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isUnlocked ? AppTheme.textPrimary : AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Achievement Detail Sheet
struct AchievementDetailSheet: View {
    let achievement: Achievement
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Icon
                ZStack {
                    Circle()
                        .fill(achievement.unlocked ? AppTheme.accentAmber.opacity(0.2) : AppTheme.surfaceMedium)
                        .frame(width: 120, height: 120)
                    
                    if achievement.unlocked {
                        Text(achievement.icon)
                            .font(.system(size: 56))
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 40))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                
                // Info
                VStack(spacing: 8) {
                    Text(achievement.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text(achievement.description)
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                
                // XP Reward
                if achievement.xpReward > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "star.fill")
                            .foregroundColor(AppTheme.accentAmber)
                        
                        Text(achievement.unlocked ? "Earned" : "Reward")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        Text("+\(achievement.xpReward) XP")
                            .font(.headline)
                            .foregroundColor(AppTheme.accentAmber)
                    }
                    .padding()
                    .background(AppTheme.accentAmber.opacity(0.1))
                    .cornerRadius(AppTheme.cornerRadiusMedium)
                }
                
                // Unlock Status
                if achievement.unlocked {
                    if let unlockedAt = achievement.unlockedAt {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            
                            Text("Unlocked on \(unlockedAt, style: .date)")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "hourglass")
                            .foregroundColor(AppTheme.textSecondary)
                        
                        Text("Keep working to unlock this achievement!")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    BadgesView()
        .environmentObject(AppViewModel())
}
