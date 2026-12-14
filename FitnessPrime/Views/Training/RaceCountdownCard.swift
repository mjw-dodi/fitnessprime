import SwiftUI

struct RaceCountdownCard: View {
    let race: MarathonRace

    private var daysUntilRace: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: race.date).day ?? 0
    }

    private var targetTimeDisplay: String {
        let hours = Int(race.targetFinishTime) / 3600
        let minutes = (Int(race.targetFinishTime) % 3600) / 60
        return "\(hours):\(String(format: "%02d", minutes))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "flag.checkered")
                    .foregroundColor(.purple)
                Text(race.name)
                    .font(.headline)
                Spacer()
            }
            HStack {
                VStack(alignment: .leading) {
                    Text("Days to Race").font(.caption).foregroundColor(.secondary)
                    Text("\(daysUntilRace)").font(.title2).fontWeight(.bold)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Target").font(.caption).foregroundColor(.secondary)
                    Text(targetTimeDisplay).font(.title2).fontWeight(.bold)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct RaceCompleteCard: View {
    let race: MarathonRace
    let action: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "flag.checkered.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.purple)
            Text("\(race.name) is behind you")
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            Text("Recover well. When you're ready, set up a plan for your next race.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: action) {
                Text("Plan Next Race")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct PlanNotStartedCard: View {
    let startDate: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Plan starts \(startDate.formatted(date: .long, time: .omitted))", systemImage: "calendar")
                .font(.headline)
            Text("Your 24-week build begins then. Until that date, keep up easy running and strength work.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct SetupCard: View {
    let action: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "figure.run.circle")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            Text("Marathon Training")
                .font(.title2)
                .fontWeight(.bold)
            Text("Set up a 24-week Galloway-style plan for your next marathon.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: action) {
                Text("Get Started")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
