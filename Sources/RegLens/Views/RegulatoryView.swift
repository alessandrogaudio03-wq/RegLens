import SwiftUI
import Charts

struct RegulatoryView: View {
    @EnvironmentObject var model: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SectionHeader(
                    title: "Regulatory exposure — 10-K text analytics",
                    subtitle: "Scans the company's latest annual report for mentions of U.S. federal agencies and computes a fragmentation-style dispersion index (1 − HHI over agency mention shares), in the spirit of the recent literature on regulatory fragmentation and multi-regulator oversight."
                )

                if model.isAnalyzingRegulatory {
                    ProgressView("Downloading and scanning the latest 10-K…")
                        .frame(maxWidth: .infinity, minHeight: 220)
                } else if let report = model.regulatoryReport {
                    reportView(report)
                } else {
                    VStack(spacing: 12) {
                        Text("Measure how many distinct federal regulators appear in the latest 10-K, and how concentrated the company's disclosed regulatory footprint is.")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Analyze latest 10-K") {
                            model.analyzeRegulatoryExposure()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isLoadingFilings)
                    }
                    .frame(maxWidth: .infinity, minHeight: 220)
                }
            }
            .padding(20)
        }
    }

    private func reportView(_ report: RegulatoryReport) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                StatCard(
                    title: "Agencies detected",
                    value: "\(report.agenciesInvolved)",
                    caption: "distinct federal regulators"
                )
                StatCard(
                    title: "Total mentions",
                    value: "\(report.totalMentions)",
                    caption: "in \(Format.abbreviated(Double(report.totalWords))) words"
                )
                StatCard(
                    title: "Intensity",
                    value: String(format: "%.2f", report.intensityPer1kWords),
                    caption: "mentions per 1,000 words"
                )
                StatCard(
                    title: "Dispersion (1 − HHI)",
                    value: String(format: "%.3f", report.dispersionIndex),
                    caption: "0 = one regulator dominates · → 1 = fragmented"
                )
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Agency mentions",
                    subtitle: "Source: \(report.source.form) filed \(report.source.filingDate)"
                )
                Chart(Array(report.mentions.prefix(12))) { m in
                    BarMark(
                        x: .value("Mentions", m.count),
                        y: .value("Agency", m.acronym)
                    )
                }
                .frame(height: CGFloat(min(report.mentions.count, 12)) * 34 + 40)
                .card()
            }

            DisclosureGroup("All detected agencies") {
                VStack(spacing: 0) {
                    ForEach(report.mentions) { m in
                        VStack(spacing: 0) {
                            HStack {
                                Text(m.acronym)
                                    .font(.system(.body, design: .monospaced).weight(.semibold))
                                    .frame(width: 76, alignment: .leading)
                                Text(m.agency)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(m.count)")
                                    .font(.system(.body, design: .monospaced))
                            }
                            .padding(.vertical, 6)
                            Divider()
                        }
                    }
                }
                .padding(.top, 6)
            }

            Button("Re-run analysis") {
                model.analyzeRegulatoryExposure()
            }
            .buttonStyle(.bordered)
        }
    }
}
