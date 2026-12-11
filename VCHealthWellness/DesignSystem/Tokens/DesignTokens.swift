import SwiftUI

/// Centralized Ventura County Health & Wellness Design System Tokens.
///
/// Provenance & Stakeholder Restrictions:
/// - `[BRAND]` Original County brand colors: Ocean Blue (#0033A1), Forest Green (#007934),
///   Sun Yellow (#F7BE00), White (#FFFFFF), Black (#000000).
/// - `[DERIVED]` Approved light tint levels ONLY: 50, 100, 200.
///   Derived shade levels 300, 700, and 900 are intentionally excluded per stakeholder direction.
/// - Sun Yellow is NEVER used as an icon color and NEVER paired with white text.
/// - `[PROPOSED]` Rectangular / minimally softened shape language (`0pt`, `2pt`, `4pt`).
/// - `[PROPOSED]` Prototype typography uses native iOS Dynamic Type system fonts pending
///   County native embedding licenses for Futura PT Condensed, Oswald, and Futura PT.
public enum VCColors {
    // MARK: - Primitive County Brand Colors [BRAND]
    public static let oceanBlue = Color(hex: 0x0033A1)
    public static let forestGreen = Color(hex: 0x007934)
    public static let sunYellow = Color(hex: 0xF7BE00)
    public static let white = Color(hex: 0xFFFFFF)
    public static let black = Color(hex: 0x000000)

    // MARK: - Approved Light Tint Ramps [DERIVED — 50, 100, 200 ONLY]
    public static let oceanBlue50 = Color(hex: 0xE6EBF6)
    public static let oceanBlue100 = Color(hex: 0xBFCCE8)
    public static let oceanBlue200 = Color(hex: 0x8099D0)

    public static let forestGreen50 = Color(hex: 0xE6F2EB)
    public static let forestGreen100 = Color(hex: 0xBFDECC)
    public static let forestGreen200 = Color(hex: 0x80BC9A)

    public static let sunYellow50 = Color(hex: 0xFEF8E6)
    public static let sunYellow100 = Color(hex: 0xFDEFBF)
    public static let sunYellow200 = Color(hex: 0xFBDE80)

    // MARK: - Light Neutral Surfaces [PROPOSED]
    public static let canvas = Color(hex: 0xF6F8FC)
    public static let surface = white
    public static let surfaceSubtle = Color(hex: 0xF0F4FA)
    public static let border = Color(hex: 0xCBD5E6)
    public static let borderStrong = oceanBlue200
    public static let borderSubtle = oceanBlue50

    // MARK: - Semantic Color Roles [PROPOSED]
    public static let primary = oceanBlue
    public static let primarySubtle = oceanBlue50
    public static let primaryMuted = oceanBlue100
    public static let primaryBorder = oceanBlue200

    public static let secondary = forestGreen
    public static let secondarySubtle = forestGreen50
    public static let secondaryMuted = forestGreen100
    public static let secondaryBorder = forestGreen200

    public static let accent = sunYellow
    public static let accentSubtle = sunYellow50
    public static let accentMuted = sunYellow100
    public static let accentBorder = sunYellow200

    // MARK: - Text Roles [BRAND / PROPOSED]
    /// `[BRAND]` Primary body copy on light surfaces uses County Black (#000000).
    public static let textDefault = black
    /// `[PROPOSED]` Secondary metadata / supporting copy extension (WCAG AA+ on white/canvas;
    /// pending County Design System sign-off vs. pure County Black for all body copy).
    public static let textSecondary = Color(hex: 0x2D3748)
    /// `[PROPOSED]` Muted caption / timestamp extension (WCAG AA on white/canvas;
    /// pending County Design System sign-off vs. pure County Black).
    public static let textMuted = Color(hex: 0x4A5568)
    /// `[BRAND]` Inverse text on dark brand actions uses County White (#FFFFFF).
    public static let textInverse = white
    public static let headingOnLight = oceanBlue
    public static let subheadingOnLight = forestGreen

    // MARK: - Activity Visualization Tokens [PROPOSED]
    public static let ringFill = oceanBlue
    public static let ringComplete = forestGreen
    public static let ringTrack = oceanBlue50
    public static let goalLine = forestGreen
}

public enum VCSpacing {
    public static let space0: CGFloat = 0
    public static let space1: CGFloat = 4
    public static let space2: CGFloat = 8
    public static let space3: CGFloat = 12
    public static let space4: CGFloat = 16
    public static let space5: CGFloat = 24
    public static let space6: CGFloat = 32
    public static let space8: CGFloat = 48
}

public enum VCRadius {
    public static let none: CGFloat = 0
    public static let sm: CGFloat = 2
    public static let md: CGFloat = 4
}

/// Native iOS Dynamic Type typography hierarchy preserving County brand roles.
/// Future production font integration point: replace `.system(...)` with licensed
/// `Futura PT Condensed Bold`, `Oswald Regular`, and `Futura PT Medium` using
/// `Font.custom(_:size:relativeTo:)` once County native embedding rights are confirmed.
public enum VCTypography {
    public static let displayHeadline = Font.system(.largeTitle, design: .default, weight: .bold).width(.condensed)
    public static let pageHeadline = Font.system(.title, design: .default, weight: .bold).width(.condensed)
    public static let sectionHeadline = Font.system(.title3, design: .default, weight: .bold).width(.condensed)
    public static let subheadline = Font.system(.headline, design: .default, weight: .regular)
    public static let bodyLarge = Font.system(.body, design: .default, weight: .medium)
    public static let body = Font.system(.body, design: .default, weight: .regular)
    public static let bodyEmphasis = Font.system(.body, design: .default, weight: .semibold)
    public static let supporting = Font.system(.callout, design: .default, weight: .regular)
    public static let caption = Font.system(.footnote, design: .default, weight: .medium)
    public static let primaryMetric = Font.system(.largeTitle, design: .default, weight: .bold).monospacedDigit()
    public static let secondaryMetric = Font.system(.title2, design: .default, weight: .bold).monospacedDigit()
    public static let buttonLabel = Font.system(.body, design: .default, weight: .semibold)
}

public extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
