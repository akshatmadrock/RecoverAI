import SwiftUI

enum AppTheme {
    static let accentGradient = LinearGradient(
        colors: [.accentColor, .teal],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func cardGradient(_ color: Color) -> LinearGradient {
        LinearGradient(
            colors: [color.opacity(0.08), color.opacity(0.02)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct GradientCard: ViewModifier {
    var color: Color = .accentColor

    func body(content: Content) -> some View {
        content
            .background(AppTheme.cardGradient(color))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(color.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: color.opacity(0.08), radius: 8, y: 4)
    }
}

extension View {
    func gradientCard(color: Color = .accentColor) -> some View {
        modifier(GradientCard(color: color))
    }
}
