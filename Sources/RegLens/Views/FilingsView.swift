import SwiftUI
import Charts

struct FilingsView: View {
    @EnvironmentObject var model: AppViewModel
    @State private var showOnlyMnA = false

    private var visibleFilings: [Filing] {
        showOnlyMnA ? model.filings.filter(\.isMnARelated) : model.filings
    }

    var body: some View {
        HSplitView {
            filingList
                .frame(minWidth: 430)
            scanPanel
                .frame(minWidth: 330)
        }
    }

    // MARK: - Filing list

    private var filingList: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                SectionHeader(
                    title: "Recent filings",
                    subtitle: "Straight from the EDGAR submissions feed"
                )
                Toggle("M&A only", isOn: $showOnlyMnA)
                    .toggleStyle(.switch)
                    .fixedSize()
            }
            .padding(16)

            if model.isLoadingFilings {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 120)
            }

            List(visibleFilings) { filing in
                FilingRow(filing: filing) {
                    model.scanFiling(filing)
                }
            }
            .listStyle(.inset)
        }
    }

    // MARK: - Fairness-opinion scan panel

    private var scanPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    title: "Fairness-opinion & COI scanner",
                    subtitle: "Pick a filing (merger proxies such as DEFM14A work best) to count disclosure language about fairness opinions and conflicts of interest — the disclosures at the center of the M&A accounting literature."
                )

                if model.isScanningFiling {
                    ProgressView("Downloading and scanning the filing…")
                        .frame(maxWidth: .infinity, minHeight: 140)
                } else if let report = model.fairnessReport {
                    VStack(alignment: .leading, spacing: 12) {
                        StatCard(
                            title: "Keyword hits",
                            value: "\(report.totalHits)",
                            caption: "\(report.source.form) · filed \(report.source.filingDate)"
                        )
                        if report.hits.isEmpty {
                            Text("No fairness-opinion or conflict-of-interest language detected in this document.")
                                .foregroundStyle(.secondary)
                        } else {
                            Chart(report.hits) { h in
                                BarMark(
                                    x: .value("Count", h.count),
                                    y: .value("Keyword", h.keyword)
                                )
                                .annotation(position: .trailing) {
                                    Text("\(h.count)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .chartXAxis(.hidden)
                            .frame(height: CGFloat(report.hits.count) * 30 + 40)
                            .card()
                        }
                    }
                } else {
                    Text("No filing scanned yet. Press “Scan” next to a filing on the left.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
        }
    }
}

struct FilingRow: View {
    let filing: Filing
    let onScan: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(filing.form)
                .font(.system(.caption, design: .monospaced).weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(
                        filing.isMnARelated
                            ? Color.orange.opacity(0.22)
                            : Color.secondary.opacity(0.12)
                    )
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(filing.filingDescription.isEmpty ? filing.primaryDocument : filing.filingDescription)
                    .lineLimit(1)
                Text(filing.filingDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let url = filing.documentURL {
                Link("Open", destination: url)
                    .font(.caption)
            }
            Button("Scan", action: onScan)
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .padding(.vertical, 3)
    }
}
