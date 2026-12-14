import SwiftUI

/// Displays an animated form demonstration by alternating between
/// 2 static images (start position and end position) every 1 second.
/// Falls back to a placeholder if images can't be loaded.
struct ExerciseImageViewer: View {
    let exerciseId: String
    @State private var currentIndex = 0
    @State private var timer: Timer?

    private var imageURLs: [URL] {
        ExerciseImageMapping.imageURLs(for: exerciseId)
    }

    var body: some View {
        Group {
            if imageURLs.isEmpty {
                placeholderView
            } else {
                AsyncImage(url: imageURLs[currentIndex]) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 300)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .cornerRadius(12)
                    case .failure:
                        placeholderView
                    @unknown default:
                        placeholderView
                    }
                }
                .id(currentIndex)
            }
        }
        .onAppear {
            startAnimation()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private var placeholderView: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("Form image not available")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }

    private func startAnimation() {
        guard imageURLs.count > 1 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            currentIndex = (currentIndex + 1) % imageURLs.count
        }
    }
}
