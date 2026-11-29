import SwiftUI

/// Drift design system: dark map, frosted glass panels, violet-to-pink accent.
enum Theme {
    static let violet = Color(red: 0.49, green: 0.36, blue: 1.0)
    static let pink = Color(red: 1.0, green: 0.30, blue: 0.62)
    static let orange = Color(red: 1.0, green: 0.58, blue: 0.30)
    static let live = Color(red: 0.20, green: 0.92, blue: 0.55)
    static let danger = Color(red: 1.0, green: 0.36, blue: 0.40)

    static let accent = LinearGradient(
        colors: [violet, pink],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let glow = LinearGradient(
        colors: [violet, pink, orange],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let stroke = Color.white.opacity(0.10)
    static let secondaryText = Color.white.opacity(0.62)
}

struct GlassBackground: ViewModifier {
    var cornerRadius: CGFloat = 24

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }
}

extension View {
    func glass(cornerRadius: CGFloat = 24) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }
}

struct GradientButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.accent)
                    .opacity(isEnabled ? 1 : 0.35)
            )
            .shadow(color: Theme.pink.opacity(isEnabled ? 0.45 : 0), radius: 16, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct GlassButtonStyle: ButtonStyle {
    var tint: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.16 : 0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Round frosted icon button used in the top bar and floating controls.
struct CircleIconButton: View {
    let systemName: String
    var isActive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isActive ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.white))
                .frame(width: 48, height: 48)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().strokeBorder(isActive ? Theme.pink.opacity(0.6) : Theme.stroke, lineWidth: 1))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }
}

/// Small pulsing "LIVE" pill shown while a location is being simulated.
struct LiveBadge: View {
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Theme.live)
                .frame(width: 8, height: 8)
                .scaleEffect(pulse ? 1.35 : 0.85)
                .opacity(pulse ? 0.6 : 1)
            Text("LIVE")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(Theme.live)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.live.opacity(0.14), in: Capsule())
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
