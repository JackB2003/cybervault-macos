import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum CyberTheme {
    static let bgVoid = Color(hex: 0x0A0014)
    static let bgPanel = Color(hex: 0x120524)
    static let bgField = Color(hex: 0x1A0930)

    static let neonCyan = Color(hex: 0x00FFF9)
    static let neonMagenta = Color(hex: 0xFF2079)
    static let neonYellow = Color(hex: 0xF9F002)

    static let textPrimary = Color(hex: 0xE8FCFF)
    static let textDim = Color(hex: 0x8892B0)

    static let mono = Font.system(.body, design: .monospaced)
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

// MARK: - Neon Glow

struct NeonGlow: ViewModifier {
    var color: Color = CyberTheme.neonCyan
    var radius: CGFloat = 8
    var lineWidth: CGFloat = 1.5
    var cornerRadius: CGFloat = 6

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(color, lineWidth: lineWidth)
            )
            .shadow(color: color.opacity(0.9), radius: radius / 2)
            .shadow(color: color.opacity(0.5), radius: radius)
    }
}

extension View {
    func neonGlow(_ color: Color = CyberTheme.neonCyan, radius: CGFloat = 8, lineWidth: CGFloat = 1.5, cornerRadius: CGFloat = 6) -> some View {
        modifier(NeonGlow(color: color, radius: radius, lineWidth: lineWidth, cornerRadius: cornerRadius))
    }
}

// MARK: - Scanline Overlay

struct ScanlineOverlay: ViewModifier {
    var spacing: CGFloat = 3
    var opacity: Double = 0.06

    func body(content: Content) -> some View {
        content.overlay(
            Canvas { context, size in
                var y: CGFloat = 0
                while y < size.height {
                    let rect = CGRect(x: 0, y: y, width: size.width, height: 1)
                    context.fill(Path(rect), with: .color(.black.opacity(opacity)))
                    y += spacing
                }
            }
            .allowsHitTesting(false)
        )
    }
}

extension View {
    func scanlines(spacing: CGFloat = 3, opacity: Double = 0.06) -> some View {
        modifier(ScanlineOverlay(spacing: spacing, opacity: opacity))
    }
}

// MARK: - Glitch Text

struct GlitchText: View {
    let text: String
    var font: Font = CyberTheme.mono(28, weight: .bold)
    var color: Color = CyberTheme.textPrimary

    @State private var offsetX: CGFloat = 0
    @State private var glitching = false

    var body: some View {
        ZStack {
            Text(text)
                .font(font)
                .foregroundColor(CyberTheme.neonMagenta)
                .offset(x: glitching ? -3 : 0)
                .opacity(glitching ? 0.8 : 0)

            Text(text)
                .font(font)
                .foregroundColor(CyberTheme.neonCyan)
                .offset(x: glitching ? 3 : 0)
                .opacity(glitching ? 0.8 : 0)

            Text(text)
                .font(font)
                .foregroundColor(color)
        }
        .onAppear { scheduleNextGlitch() }
    }

    private func scheduleNextGlitch() {
        let delay = Double.random(in: 1.5...4.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            withAnimation(.easeInOut(duration: 0.06)) {
                glitching = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.easeInOut(duration: 0.06)) {
                    glitching = false
                }
                scheduleNextGlitch()
            }
        }
    }
}

// MARK: - Neon Button Style

struct NeonButtonStyle: ButtonStyle {
    var color: Color = CyberTheme.neonCyan

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CyberTheme.mono(13, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(CyberTheme.bgField)
            .neonGlow(color, radius: configuration.isPressed ? 12 : 6, cornerRadius: 4)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Neon Text Field Style

struct NeonFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .font(CyberTheme.mono)
            .foregroundColor(CyberTheme.textPrimary)
            .padding(10)
            .background(CyberTheme.bgField)
            .neonGlow(CyberTheme.neonCyan.opacity(0.6), radius: 4, lineWidth: 1, cornerRadius: 4)
    }
}
