import SwiftUI

/// Help & Support center covering Getting Started, FAQs, Apple Health setup, wearables,
/// synchronization troubleshooting, missing activity, historical sync, and wellness incentive info.
public struct HelpSupportView: View {
    @Environment(AppContainer.self) private var container
    @State private var topics: [SupportTopic] = []
    @State private var searchText: String = ""

    public init() {}

    private var filteredTopics: [SupportTopic] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return topics }
        return topics.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.category.localizedCaseInsensitiveContains(query) ||
            $0.body.localizedCaseInsensitiveContains(query)
        }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Help & Support",
                    subtitle: "Guides, troubleshooting, and County Wellness program answers"
                )

                SearchField(placeholder: "Search help topics...", text: $searchText)

                ForEach(filteredTopics) { topic in
                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space2) {
                            HStack {
                                Badge(topic.category, tone: .primary)
                                if topic.isPlaceholderGuidance {
                                    Spacer()
                                    Badge("Placeholder", tone: .accent)
                                }
                            }
                            Text(topic.title)
                                .font(VCTypography.bodyEmphasis)
                                .foregroundStyle(VCColors.headingOnLight)
                            Text(topic.body)
                                .font(VCTypography.supporting)
                                .foregroundStyle(VCColors.textSecondary)
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Help & Support")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            topics = await container.preferencesRepository.fetchSupportTopics()
        }
    }
}

/// Clearly identified draft prototype privacy information (not an approved County legal notice).
public struct PrivacyNoticeView: View {
    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Privacy Information",
                    subtitle: "Draft Prototype Summary · Version PROTOTYPE-DRAFT-2027.1"
                )

                FeedbackBanner(
                    title: "Prototype Draft Notice",
                    message: "This text is a placeholder summary for stakeholder review only and is NOT an officially approved County of Ventura legal privacy notice.",
                    tone: .accent,
                    systemImage: "exclamationmark.triangle.fill"
                )

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        Text("DATA MINIMIZATION PRINCIPLES")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("• Read-Only Step Counts: The initial iOS application requests read-only Apple Health access to step-count data only.")
                        Text("• Excluded Categories: Medical records, heart rate, sleep, nutrition, weight, blood pressure, and reproductive health data are never requested.")
                        Text("• Employee Privacy: Individual employee activity records are not automatically exposed to supervisors, agency managers, or coworkers.")
                        Text("• No Advertising or Commercial Tracking: The platform is advertisement-free and includes zero commercial ad or analytics SDKs.")
                        Text("• Demonstration Mode Isolation: Default demonstration screens use synthetic data only and do not read or transmit personal Apple Health data.")
                    }
                    .font(VCTypography.supporting)
                    .foregroundStyle(VCColors.textSecondary)
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Privacy Notice")
        .navigationBarTitleDisplayMode(.inline)
    }
}
