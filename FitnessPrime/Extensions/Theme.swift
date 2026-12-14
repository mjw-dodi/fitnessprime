import SwiftUI

// MARK: - App Theme
struct AppTheme {
    // MARK: - Colors
    static let primaryNavy = Color(red: 0.102, green: 0.137, blue: 0.196) // #1a2332
    static let secondaryNavy = Color(red: 0.149, green: 0.196, blue: 0.267) // #263244
    static let accentAmber = Color(red: 0.831, green: 0.635, blue: 0.329) // #d4a254
    static let accentGold = Color(red: 0.918, green: 0.757, blue: 0.463) // #eac176
    
    static let surfaceLight = Color(red: 0.961, green: 0.957, blue: 0.945) // #f5f4f1
    static let surfaceMedium = Color(red: 0.925, green: 0.914, blue: 0.894) // #ece9e4
    static let textPrimary = Color(red: 0.102, green: 0.137, blue: 0.196)
    static let textSecondary = Color(red: 0.4, green: 0.435, blue: 0.498)
    
    static let success = Color(red: 0.298, green: 0.686, blue: 0.314)
    static let warning = Color(red: 1.0, green: 0.596, blue: 0.0)
    static let error = Color(red: 0.898, green: 0.224, blue: 0.208)
    
    // MARK: - Gradients
    static let primaryGradient = LinearGradient(
        colors: [primaryNavy, secondaryNavy],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let accentGradient = LinearGradient(
        colors: [accentAmber, accentGold],
        startPoint: .leading,
        endPoint: .trailing
    )
    
    static let cardGradient = LinearGradient(
        colors: [Color.white, surfaceLight],
        startPoint: .top,
        endPoint: .bottom
    )
    
    // MARK: - Shadows
    static let cardShadow = Color.black.opacity(0.08)
    static let buttonShadow = Color.black.opacity(0.15)
    
    // MARK: - Corner Radius
    static let cornerRadiusSmall: CGFloat = 8
    static let cornerRadiusMedium: CGFloat = 12
    static let cornerRadiusLarge: CGFloat = 16
    static let cornerRadiusXL: CGFloat = 24
    
    // MARK: - Spacing
    static let spacingXS: CGFloat = 4
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 16
    static let spacingL: CGFloat = 24
    static let spacingXL: CGFloat = 32
    static let spacingXXL: CGFloat = 48
}

// MARK: - Custom View Modifiers
struct CardStyle: ViewModifier {
    var padding: CGFloat = AppTheme.spacingM
    
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusLarge)
            .shadow(color: AppTheme.cardShadow, radius: 8, x: 0, y: 4)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) var isEnabled
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                isEnabled ? AppTheme.accentGradient : LinearGradient(colors: [Color.gray], startPoint: .leading, endPoint: .trailing)
            )
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.medium)
            .foregroundColor(AppTheme.primaryNavy)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white)
            .cornerRadius(AppTheme.cornerRadiusMedium)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium)
                    .stroke(AppTheme.primaryNavy.opacity(0.2), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SelectableChipStyle: ViewModifier {
    let isSelected: Bool
    
    func body(content: Content) -> some View {
        content
            .font(.subheadline)
            .fontWeight(.medium)
            .foregroundColor(isSelected ? .white : AppTheme.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? AppTheme.primaryNavy : Color.white)
            .cornerRadius(AppTheme.cornerRadiusLarge)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge)
                    .stroke(isSelected ? Color.clear : AppTheme.primaryNavy.opacity(0.2), lineWidth: 1)
            )
    }
}

// MARK: - View Extensions
extension View {
    func cardStyle(padding: CGFloat = AppTheme.spacingM) -> some View {
        modifier(CardStyle(padding: padding))
    }
    
    func selectableChip(isSelected: Bool) -> some View {
        modifier(SelectableChipStyle(isSelected: isSelected))
    }
}

// MARK: - Custom Components
struct ProgressBar: View {
    let progress: Double
    var height: CGFloat = 8
    var backgroundColor: Color = AppTheme.surfaceMedium
    var foregroundColor: Color = AppTheme.accentAmber
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(backgroundColor)
                
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(foregroundColor)
                    .frame(width: geometry.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: height)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    var color: Color = AppTheme.accentAmber
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
}

struct XPProgressView: View {
    let level: Int
    let progress: Double
    let xpToNext: Int
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundColor(AppTheme.accentAmber)
                    Text("Level \(level)")
                        .font(.headline)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                Text("\(xpToNext) XP to next")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            ProgressBar(progress: progress)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(AppTheme.cornerRadiusMedium)
        .shadow(color: AppTheme.cardShadow, radius: 4, x: 0, y: 2)
    }
}

// MARK: - Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    
    let tabs = [
        ("Workout", "figure.strengthtraining.traditional"),
        ("Training", "figure.run"),
        ("Nutrition", "fork.knife"),
        ("Progress", "chart.line.uptrend.xyaxis"),
        ("Badges", "trophy.fill"),
        ("Settings", "gearshape.fill")
    ]
    
    var body: some View {
        HStack {
            ForEach(0..<tabs.count, id: \.self) { index in
                Spacer()
                
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = index
                    }
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: tabs[index].1)
                            .font(.system(size: 22))
                        
                        Text(tabs[index].0)
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(selectedTab == index ? AppTheme.accentAmber : .white.opacity(0.6))
                }
                
                Spacer()
            }
        }
        .padding(.vertical, 12)
        .padding(.bottom, 20) // Safe area
        .background(AppTheme.primaryNavy)
    }
}
