import SwiftUI

struct NoorCard<Content: View>: View {
    let padding: CGFloat
    let content: Content

    init(padding: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(NoorTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 14, x: 0, y: 6)
    }
}

struct ScreenHeader<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(NoorTheme.inkSoft)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(_ title: String, subtitle: String? = nil) {
        self.init(title, subtitle: subtitle) { EmptyView() }
    }
}

struct RoundIconButton: View {
    let icon: String
    var tint: Color = NoorTheme.ink
    var background: Color = Color.white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(background)
                .clipShape(Circle())
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(icon)
    }
}

struct IconBadge: View {
    let icon: String
    var tint: Color = NoorTheme.emerald
    var size: CGFloat = 40
    var filled: Bool = false

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.4, weight: .semibold))
            .foregroundStyle(filled ? Color.white : tint)
            .frame(width: size, height: size)
            .background(filled ? tint : tint.opacity(0.13))
            .clipShape(Circle())
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = NoorTheme.emerald
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.14))
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, value)) * geometry.size.width)
            }
        }
        .frame(height: height)
    }
}

struct ProgressRing<Content: View>: View {
    let progress: Double
    var tint: Color = NoorTheme.emerald
    var lineWidth: CGFloat = 10
    var size: CGFloat = 120
    let content: Content

    init(
        progress: Double,
        tint: Color = NoorTheme.emerald,
        lineWidth: CGFloat = 10,
        size: CGFloat = 120,
        @ViewBuilder content: () -> Content
    ) {
        self.progress = progress
        self.tint = tint
        self.lineWidth = lineWidth
        self.size = size
        self.content = content()
    }

    private var clamped: CGFloat {
        CGFloat(max(0, min(1, progress)))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.7), tint], center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .opacity(clamped > 0 ? 1 : 0)
            content
        }
        .frame(width: size, height: size)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = NoorTheme.pine

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(tint.opacity(configuration.isPressed ? 0.82 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = NoorTheme.pine

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(tint.opacity(configuration.isPressed ? 0.18 : 0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ChipButtonStyle: ButtonStyle {
    var tint: Color = NoorTheme.pine

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(tint.opacity(configuration.isPressed ? 0.2 : 0.11))
            .clipShape(Capsule())
    }
}

struct TagView: View {
    let text: String
    var icon: String? = nil
    var tint: Color = NoorTheme.emerald

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon).font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.vertical, 6)
        .padding(.horizontal, 9)
        .background(tint.opacity(0.12))
        .clipShape(Capsule())
    }
}

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        NoorCard {
            VStack(spacing: 12) {
                IconBadge(icon: icon, tint: NoorTheme.emerald, size: 52)
                Text(title)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .multilineTextAlignment(.center)
                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
    }
}

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    init(_ title: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(NoorTheme.ink)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(NoorTheme.pine)
            }
        }
    }
}

struct FormField<Content: View>: View {
    let label: String
    let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label.uppercased())
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(NoorTheme.inkSoft)
            content
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(NoorTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: 0xF7F3EB))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

struct SheetHeader: View {
    let title: String
    var saveTitle: String = "Bewaar"
    var canSave: Bool = true
    var onClose: () -> Void
    var onSave: () -> Void

    var body: some View {
        HStack {
            Button("Annuleer", action: onClose)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(NoorTheme.inkSoft)
            Spacer()
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(NoorTheme.ink)
            Spacer()
            Button(saveTitle, action: onSave)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(canSave ? NoorTheme.pine : NoorTheme.inkSoft.opacity(0.5))
                .disabled(!canSave)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
}

struct MealBadge: View {
    let meal: Meal

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: meal.icon)
                .font(.system(size: 12, weight: .semibold))
            Text(meal.title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
        }
        .foregroundStyle(meal.tint)
    }
}

struct StatTile: View {
    let icon: String
    let title: String
    let value: String
    let detail: String
    let progress: Double
    let tint: Color

    var body: some View {
        NoorCard(padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    IconBadge(icon: icon, tint: tint, size: 34)
                    Spacer()
                    Text(title)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(NoorTheme.inkSoft)
                }
                Text(value)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(NoorTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(detail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(NoorTheme.inkSoft)
                    .lineLimit(1)
                ProgressBar(value: progress, tint: tint, height: 6)
            }
        }
    }
}
