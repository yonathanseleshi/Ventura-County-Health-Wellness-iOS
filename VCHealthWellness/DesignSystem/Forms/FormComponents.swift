import SwiftUI

public struct LabeledTextField: View {
    public let label: String
    public let placeholder: String
    @Binding public var text: String
    public var keyboardType: UIKeyboardType
    public var helperText: String?

    public init(
        label: String,
        placeholder: String,
        text: Binding<String>,
        keyboardType: UIKeyboardType = .default,
        helperText: String? = nil
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.keyboardType = keyboardType
        self.helperText = helperText
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space1) {
            Text(label)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            TextField(placeholder, text: $text)
                .font(VCTypography.body)
                .keyboardType(keyboardType)
                .padding(.horizontal, VCSpacing.space3)
                .frame(minHeight: 44)
                .background(VCColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                        .stroke(VCColors.borderStrong, lineWidth: 1)
                )
            if let helperText {
                Text(helperText)
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
            }
        }
    }
}

public struct SearchField: View {
    public let placeholder: String
    @Binding public var text: String

    public init(placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }

    public var body: some View {
        HStack(spacing: VCSpacing.space2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(VCColors.textMuted)
                .accessibilityHidden(true)
            TextField(placeholder, text: $text)
                .font(VCTypography.body)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(VCColors.textMuted)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, VCSpacing.space3)
        .frame(minHeight: 44)
        .background(VCColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                .stroke(VCColors.border, lineWidth: 1)
        )
    }
}

public struct ToggleRow: View {
    public let title: String
    public var subtitle: String?
    @Binding public var isOn: Bool
    public var isDisabled: Bool

    public init(title: String, subtitle: String? = nil, isOn: Binding<Bool>, isDisabled: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
        self.isDisabled = isDisabled
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                if let subtitle {
                    Text(subtitle)
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textMuted)
                }
            }
        }
        .tint(VCColors.primary)
        .disabled(isDisabled)
        .frame(minHeight: 44)
    }
}

public struct FormValidationMessage: View {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        HStack(alignment: .top, spacing: VCSpacing.space2) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(VCColors.black)
                .accessibilityHidden(true)
            Text(message)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textDefault)
        }
        .padding(VCSpacing.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VCColors.sunYellow50)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous)
                .stroke(VCColors.sunYellow200, lineWidth: 1)
        )
    }
}
