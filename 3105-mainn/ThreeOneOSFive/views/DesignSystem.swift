import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.24, green: 0.84, blue: 0.54)
    static let subtleAccent = Color(red: 0.78, green: 0.81, blue: 0.88)
    static let pageBackground = Color(red: 0.039, green: 0.039, blue: 0.047)
    static let cardBackground = Color(red: 0.075, green: 0.075, blue: 0.094)
    static let cardElevated = Color(red: 0.110, green: 0.110, blue: 0.137)
    static let consoleBackground = Color(red: 0.055, green: 0.055, blue: 0.070)
    static let cardBorder = Color.white.opacity(0.085)
    static let bracketStroke = Color.white.opacity(0.24)
    static let textPrimary = Color.white.opacity(0.95)
    static let textSecondary = Color(red: 0.56, green: 0.56, blue: 0.62)
    static let statusGreen = Color(red: 0.24, green: 0.85, blue: 0.54)
    static let statusAmber = Color(red: 0.96, green: 0.66, blue: 0.22)
    static let statusRed = Color(red: 0.96, green: 0.38, blue: 0.40)

    static let pageInset: CGFloat = 16
    static let rowIconSize: CGFloat = 17
    static let rowIconFrame: CGFloat = 30
    static let fileRowIconSize: CGFloat = 17
    static let fileRowIconFrame: CGFloat = 32
    static let fileRowHeight: CGFloat = 60
    static let appIconSize: CGFloat = 32
    static let emptyIconSize: CGFloat = 30
    static let selectionIconSize: CGFloat = 18
    static let contentCardCornerRadius: CGFloat = 18
    static let contentCardInset: CGFloat = 16
    static let contentCardPadding: CGFloat = 16
}

struct AppCardBorder: View {
    var cornerRadius: CGFloat = AppTheme.contentCardCornerRadius
    var color: Color = AppTheme.cardBorder
    var lineWidth: CGFloat = 1

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(color, lineWidth: lineWidth)
            .accessibilityHidden(true)
    }
}

struct CornerBracketsOverlay: View {
    var cornerRadius: CGFloat = AppTheme.contentCardCornerRadius
    var length: CGFloat = 10
    var color: Color = AppTheme.bracketStroke

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let inset: CGFloat = 6
            Path { p in
                // Top-left
                p.move(to: CGPoint(x: inset, y: inset + length))
                p.addLine(to: CGPoint(x: inset, y: inset))
                p.addLine(to: CGPoint(x: inset + length, y: inset))
                // Top-right
                p.move(to: CGPoint(x: w - inset - length, y: inset))
                p.addLine(to: CGPoint(x: w - inset, y: inset))
                p.addLine(to: CGPoint(x: w - inset, y: inset + length))
                // Bottom-left
                p.move(to: CGPoint(x: inset, y: h - inset - length))
                p.addLine(to: CGPoint(x: inset, y: h - inset))
                p.addLine(to: CGPoint(x: inset + length, y: h - inset))
                // Bottom-right
                p.move(to: CGPoint(x: w - inset - length, y: h - inset))
                p.addLine(to: CGPoint(x: w - inset, y: h - inset))
                p.addLine(to: CGPoint(x: w - inset, y: h - inset - length))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.1, lineCap: .square))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ObsidianCardModifier: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.contentCardCornerRadius
    var fill: Color = AppTheme.cardBackground
    var showBrackets: Bool = false
    var dashed: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                fill,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay {
                if dashed {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            Color.white.opacity(0.16),
                            style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                        )
                        .allowsHitTesting(false)
                } else {
                    AppCardBorder(cornerRadius: cornerRadius)
                }
            }
            .overlay {
                if showBrackets {
                    CornerBracketsOverlay(cornerRadius: cornerRadius)
                }
            }
    }
}

extension View {
    func obsidianCard(
        cornerRadius: CGFloat = AppTheme.contentCardCornerRadius,
        fill: Color = AppTheme.cardBackground,
        showBrackets: Bool = false,
        dashed: Bool = false
    ) -> some View {
        modifier(
            ObsidianCardModifier(
                cornerRadius: cornerRadius,
                fill: fill,
                showBrackets: showBrackets,
                dashed: dashed
            )
        )
    }
}

struct StatusPillBadge: View {
    let text: String
    var color: Color = AppTheme.statusGreen
    var showDot: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            if showDot {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                    .shadow(color: color.opacity(0.8), radius: 3)
            }
            Text(text)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.14), in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(color.opacity(0.32), lineWidth: 0.8)
        }
        .fixedSize()
    }
}

struct TopCircleButton: View {
    let systemName: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppTheme.textPrimary)
                .frame(width: 38, height: 38)
                .background(AppTheme.cardElevated, in: Circle())
                .overlay {
                    Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct AppRowIcon: View {
    let systemName: String
    var tint: Color = AppTheme.subtleAccent
    var symbolSize: CGFloat = AppTheme.rowIconSize
    var frameSize: CGFloat = AppTheme.rowIconFrame

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(tint.opacity(0.14))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(tint.opacity(0.22), lineWidth: 0.6)
                }
            Image(systemName: systemName)
                .font(.system(size: symbolSize, weight: .medium))
                .foregroundStyle(tint)
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }
}

struct AppSearchField: View {
    @Binding var text: String
    let prompt: String
    let clearLabel: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppTheme.textSecondary)
                .accessibilityHidden(true)

            TextField(prompt, text: $text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 38)
        .background(
            AppTheme.cardElevated,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.8)
        }
        .padding(.horizontal, AppTheme.pageInset)
        .padding(.vertical, 8)
        .background(AppTheme.pageBackground)
    }
}

struct AppLogo: View {
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let icon = UIImage(named: "AppBrandLogo")
                ?? UIImage(named: "AppIcon60x60")
                ?? Bundle.main.path(forResource: "AppIcon60x60@2x", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
                ?? UIImage(named: "AppIcon") {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "slider.horizontal.3")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8)
        }
        .accessibilityHidden(true)
    }
}
