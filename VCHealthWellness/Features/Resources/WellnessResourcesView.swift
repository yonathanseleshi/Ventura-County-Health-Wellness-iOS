import SwiftUI

/// Connects employees to the official Ventura County Wellness website using native `Link`.
public struct WellnessResourcesView: View {
    @Environment(AppContainer.self) private var container
    @State private var links: [ResourceLink] = []

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Wellness Resources",
                    subtitle: "Official Ventura County employee health and well-being resources"
                )

                ForEach(links) { link in
                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space2) {
                            Badge(link.category, tone: .secondary)
                            Text(link.label)
                                .font(VCTypography.bodyEmphasis)
                                .foregroundStyle(VCColors.headingOnLight)
                            Text(link.description)
                                .font(VCTypography.supporting)
                                .foregroundStyle(VCColors.textSecondary)
                            if let url = URL(string: link.urlString) {
                                Link(destination: url) {
                                    HStack {
                                        Text("Open \(link.urlString)")
                                            .font(VCTypography.caption.weight(.semibold))
                                        Spacer()
                                        Image(systemName: "arrow.up.right.square.fill")
                                    }
                                    .foregroundStyle(VCColors.oceanBlue)
                                    .frame(minHeight: 44)
                                }
                            }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Wellness Resources")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            links = await container.preferencesRepository.fetchResourceLinks()
        }
    }
}
