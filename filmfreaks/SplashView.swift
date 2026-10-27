internal import SwiftUI

/// Static branding. The process-owned presentation host supplies the sole fade.
struct SplashView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, Color(red: 0.05, green: 0.05, blue: 0.15)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            VStack(spacing: 24) {
                clapperView.accessibilityHidden(true)
                Text("TMC - The Movie Club")
                    .foregroundStyle(.white)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
        .accessibilityElement(children: .combine)
    }

    private var clapperView: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(.white)
                .frame(width: 180, height: 110)
                .shadow(radius: 10)
            RoundedRectangle(cornerRadius: 10)
                .fill(.white)
                .frame(width: 180, height: 40)
                .offset(y: -26)
                .shadow(radius: 6)
            HStack(spacing: 4) {
                ForEach(0..<6) { index in
                    Rectangle()
                        .fill(index.isMultiple(of: 2) ? Color.black : Color.clear)
                        .frame(width: 20, height: 8)
                }
            }
            .offset(x: 10, y: -18)
        }
    }
}

#Preview {
    SplashView()
}
