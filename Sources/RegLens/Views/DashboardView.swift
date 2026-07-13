import SwiftUI
import Charts

struct DashboardView: View {
    @EnvironmentObject var model: AppViewModel

    var body: some View {
        ScrollView {
            if model.isLoadingFundamentals {
                ProgressView("Loading XBRL fundamentals from EDGAR…")
                    .frame(maxWidth: .infinity, minHeight: 300)
            } else if let e = model.extract, !e.isEmpty {
                VStack(alignment: .leading, spacing: 22) {
                    headline(e)
                    revenueChart(e)
                    ratioGrid(e)
                }
                .padding(20)
            } else {
                Text("No structured XBRL data is available for this company.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 300)
            }
        }
    }

    // MARK: - Headline stats

    private func headline(_ e: FundamentalsEngine.Extract) -> some View {
        let latestRevenue = e.revenue.last
        let latestNI = e.netIncome.last
        let latestAssets = e.assets.last
        let latestROA = e.ratios.first { $0.name.hasPrefix("ROA") }?.points.last

        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
            StatCard(
                title: "Revenue",
                value: latestRevenue.map { "$" + Format.abbreviated($0.value) } ?? "—",
                caption: latestRevenue.map { "FY \($0.year)" }
            )
            StatCard(
                title: "Net income",
                value: latestNI.map { "$" + Format.abbreviated($0.value) } ?? "—",
                caption: latestNI.map { "FY \($0.year)" }
            )
            StatCard(
                title: "Total assets",
                value: latestAssets.map { "$" + Format.abbreviated($0.value) } ?? "—",
                caption: latestAssets.map { "FY \($0.year)" }
            )
            StatCard(
                title: "ROA",
                value: latestROA.map { Format.percent($0.value) } ?? "—",
                caption: latestROA.map { "FY \($0.year)" }
            )
        }
    }

    // MARK: - Revenue & net income chart

    private func revenueChart(_ e: FundamentalsEngine.Extract) -> some View {
        let yearDomain = Set(e.revenue.map(\.year))
            .union(e.netIncome.map(\.year))
            .sorted()
            .map { String($0) }

        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Revenue & net income",
                subtitle: "Annual figures extracted from 10-K XBRL filings"
            )
            Chart {
                ForEach(e.revenue) { p in
                    BarMark(
                        x: .value("Year", String(p.year)),
                        y: .value("USD", p.value)
                    )
                    .foregroundStyle(by: .value("Series", "Revenue"))
                }
                ForEach(e.netIncome) { p in
                    LineMark(
                        x: .value("Year", String(p.year)),
                        y: .value("USD", p.value)
                    )
                    .foregroundStyle(by: .value("Series", "Net income"))
                    .symbol(Circle())
                }
            }
            .chartXScale(domain: yearDomain)
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(Format.abbreviated(v))
                        }
                    }
                }
            }
            .frame(height: 240)
            .card()
        }
    }

    // MARK: - Ratio panel

    private func ratioGrid(_ e: FundamentalsEngine.Extract) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Ratio panel",
                subtitle: "The outcome variables most used in empirical accounting research: profitability, leverage, growth, and SG&A intensity (a standard compliance-cost proxy)"
            )
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(e.ratios) { ratio in
                    RatioCard(ratio: ratio)
                }
            }
        }
    }
}

struct RatioCard: View {
    let ratio: RatioSeries

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(ratio.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer()
                if let last = ratio.points.last {
                    Text(Format.percent(last.value))
                        .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                }
            }
            Chart(ratio.points) { p in
                LineMark(
                    x: .value("Year", String(p.year)),
                    y: .value("Value", p.value)
                )
                AreaMark(
                    x: .value("Year", String(p.year)),
                    y: .value("Value", p.value)
                )
                .opacity(0.12)
            }
            .chartXAxis(.hidden)
            .frame(height: 90)
        }
        .card()
    }
}
