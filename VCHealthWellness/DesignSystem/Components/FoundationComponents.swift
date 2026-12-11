import SwiftUI

/// Text-based compact application identifier used when official County logo assets
/// cannot meet the 300px/450px digital minimum widths or have not yet been supplied.
public struct BrandLockup: View {
    public var subtitle: String?

    public init(subtitle: String? = "County of Ventura · Employee Wellness") {
        self.subtitle = subtitle
    }

    public var body: some View {
        HStack(spacing: VCSpacing.space3) {
            Rectangle()
                .fill(VCColors.oceanBlue)
                .frame(width: 4, height: 36)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(VCColors.sunYellow)
                        .frame(width: 4, height: 10)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("VENTURA COUNTY HEALTH & WELLNESS")
                    .font(VCTypography.sectionHeadline)
                    .foregroundStyle(VCColors.headingOnLight)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.subheadingOnLight)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PageHeader: View {
    public let title: String
    public var subtitle: String?

    public init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space1) {
            Text(title.uppercased())
                .font(VCTypography.pageHeadline)
                .foregroundStyle(VCColors.headingOnLight)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(VCTypography.subheadline)
                    .foregroundStyle(VCColors.subheadingOnLight)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public struct SectionHeader: View {
    public let title: String
    public var trailingActionTitle: String?
    public var trailingActionID: String?
    public var trailingAction: (() -> Void)?

    public init(
        title: String,
        trailingActionTitle: String? = nil,
        trailingActionID: String? = nil,
        trailingAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.trailingActionTitle = trailingActionTitle
        self.trailingActionID = trailingActionID
        self.trailingAction = trailingAction
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(VCTypography.sectionHeadline)
                .foregroundStyle(VCColors.headingOnLight)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: VCSpacing.space2)
            if let trailingActionTitle, let trailingAction {
                Button(trailingActionTitle, action: trailingAction)
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.primary)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier(trailingActionID ?? "")
            }
        }
    }
}

/// Rectangular / minimally softened light card surface following County brand language.
public struct ContentCard<Content: View>: View {
    public var backgroundColor: Color
    public var borderColor: Color
    public var accentBarColor: Color?
    @ViewBuilder public let content: () -> Content

    public init(
        backgroundColor: Color = VCColors.surface,
        borderColor: Color = VCColors.border,
        accentBarColor: Color? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.accentBarColor = accentBarColor
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let accentBarColor {
                Rectangle()
                    .fill(accentBarColor)
                    .frame(height: 3)
                    .accessibilityHidden(true)
            }
            content()
                .padding(VCSpacing.space4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                .stroke(borderColor, lineWidth: 1)
        )
    }
}

public struct PrimaryButton: View {
    public let title: String
    public var systemImage: String?
    public var isLoading: Bool
    public var isDisabled: Bool
    public var accessibilityID: String?
    public let action: () -> Void

    public init(
        title: String,
        systemImage: String? = nil,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        accessibilityID: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.accessibilityID = accessibilityID
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: VCSpacing.space2) {
                if isLoading {
                    ProgressView()
                        .tint(VCColors.textInverse)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(VCTypography.buttonLabel)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, VCSpacing.space4)
            .foregroundStyle(VCColors.textInverse)
            .background(isDisabled ? VCColors.oceanBlue200 : VCColors.primary)
            .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        }
        .disabled(isDisabled || isLoading)
        .accessibilityIdentifier(accessibilityID ?? "")
    }
}

public struct SecondaryButton: View {
    public let title: String
    public var systemImage: String?
    public var isDisabled: Bool
    public var accessibilityID: String?
    public let action: () -> Void

    public init(
        title: String,
        systemImage: String? = nil,
        isDisabled: Bool = false,
        accessibilityID: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isDisabled = isDisabled
        self.accessibilityID = accessibilityID
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: VCSpacing.space2) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(VCTypography.buttonLabel)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .padding(.horizontal, VCSpacing.space4)
            .foregroundStyle(isDisabled ? VCColors.textMuted : VCColors.primary)
            .background(VCColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                    .stroke(isDisabled ? VCColors.border : VCColors.primary, lineWidth: 1.5)
            )
        }
        .disabled(isDisabled)
        .accessibilityIdentifier(accessibilityID ?? "")
    }
}

public enum VCStatusTone {
    case primary
    case secondary
    case accent
    case neutral

    var background: Color {
        switch self {
        case .primary: return VCColors.oceanBlue50
        case .secondary: return VCColors.forestGreen50
        case .accent: return VCColors.sunYellow50
        case .neutral: return VCColors.surfaceSubtle
        }
    }

    var border: Color {
        switch self {
        case .primary: return VCColors.oceanBlue200
        case .secondary: return VCColors.forestGreen200
        case .accent: return VCColors.sunYellow200
        case .neutral: return VCColors.border
        }
    }

    /// Foreground color — never uses Sun Yellow for icons or white text on Sun Yellow.
    var foreground: Color {
        switch self {
        case .primary: return VCColors.oceanBlue
        case .secondary: return VCColors.forestGreen
        case .accent: return VCColors.black
        case .neutral: return VCColors.textSecondary
        }
    }
}

public struct StatusLabel: View {
    public let text: String
    public var systemImage: String?
    public var tone: VCStatusTone

    public init(text: String, systemImage: String? = nil, tone: VCStatusTone = .primary) {
        self.text = text
        self.systemImage = systemImage
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: VCSpacing.space1) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(VCTypography.caption)
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, VCSpacing.space2)
        .padding(.vertical, VCSpacing.space1)
        .background(tone.background)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous)
                .stroke(tone.border, lineWidth: 1)
        )
    }
}

public struct Badge: View {
    public let text: String
    public var tone: VCStatusTone

    public init(_ text: String, tone: VCStatusTone = .primary) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        StatusLabel(text: text, systemImage: nil, tone: tone)
    }
}

public struct VCDivider: View {
    public init() {}

    public var body: some View {
        Rectangle()
            .fill(VCColors.borderSubtle)
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

public struct MetricCard: View {
    public let title: String
    public let value: String
    public var detail: String?
    public var tone: VCStatusTone

    public init(title: String, value: String, detail: String? = nil, tone: VCStatusTone = .neutral) {
        self.title = title
        self.value = value
        self.detail = detail
        self.tone = tone
    }

    public var body: some View {
        ContentCard(backgroundColor: tone == .neutral ? VCColors.surface : tone.background, borderColor: tone.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space1) {
                Text(title)
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textSecondary)
                Text(value)
                    .font(VCTypography.secondaryMetric)
                    .foregroundStyle(VCColors.textDefault)
                if let detail {
                    Text(detail)
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textMuted)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Foundation Components") {
    ScrollView {
        VStack(spacing: 16) {
            BrandLockup()
            PageHeader(title: "Dashboard", subtitle: "Thursday, July 15, 2027")
            StatusLabel(text: "Goal Achieved", systemImage: "checkmark.circle.fill", tone: .secondary)
            PrimaryButton(title: "Sync Now", systemImage: "arrow.triangle.2.circlepath") {}
            SecondaryButton(title: "View Activity History") {}
        }
        .padding()
    }
    .background(VCColors.canvas)
}
