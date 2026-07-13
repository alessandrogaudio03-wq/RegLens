import Foundation

/// Extracts clean fiscal-year series from raw XBRL company facts and derives
/// the outcome variables most used in empirical accounting/finance research:
/// profitability (ROA, ROE, margins), leverage, growth, and SG&A intensity
/// (a standard proxy for administrative/compliance costs).
enum FundamentalsEngine {

    struct Extract {
        var revenue: [AnnualValue] = []
        var netIncome: [AnnualValue] = []
        var assets: [AnnualValue] = []
        var equity: [AnnualValue] = []
        var liabilities: [AnnualValue] = []
        var sga: [AnnualValue] = []
        var ratios: [RatioSeries] = []

        var isEmpty: Bool {
            revenue.isEmpty && netIncome.isEmpty && assets.isEmpty
        }
    }

    static func extract(from facts: CompanyFacts) -> Extract {
        let gaap = facts.facts["us-gaap"] ?? [:]

        func series(_ tags: [String], flow: Bool) -> [AnnualValue] {
            // Firms switch US-GAAP tags over time (banks especially), so we
            // build a candidate series per tag and keep the one with the most
            // recent data — tie-broken by length.
            var best: [AnnualValue] = []
            for tag in tags {
                guard let concept = gaap[tag], let points = concept.units["USD"] else { continue }
                let annual = annualSeries(points, flow: flow)
                guard !annual.isEmpty else { continue }
                let bestLatest = best.last?.year ?? Int.min
                let candidateLatest = annual.last?.year ?? Int.min
                if candidateLatest > bestLatest ||
                    (candidateLatest == bestLatest && annual.count > best.count) {
                    best = annual
                }
            }
            return best
        }

        var e = Extract()
        e.revenue = series(
            ["Revenues",
             "RevenueFromContractWithCustomerExcludingAssessedTax",
             "SalesRevenueNet",
             "RevenueFromContractWithCustomerIncludingAssessedTax",
             "RevenuesNetOfInterestExpense",            // banks / broker-dealers
             "InterestAndDividendIncomeOperating"],     // banks (gross interest income)
            flow: true
        )
        e.netIncome = series(["NetIncomeLoss", "ProfitLoss"], flow: true)
        e.assets = series(["Assets"], flow: false)
        e.equity = series(
            ["StockholdersEquity",
             "StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest"],
            flow: false
        )
        e.liabilities = series(["Liabilities"], flow: false)
        e.sga = series(
            ["SellingGeneralAndAdministrativeExpense",
             "GeneralAndAdministrativeExpense"],
            flow: true
        )

        e.ratios = buildRatios(e)
        return e
    }

    // MARK: - Annual series cleaning

    /// Keeps fiscal-year data points reported in 10-K filings, de-duplicated
    /// by period-end year (restatements resolve to the most recently filed value).
    private static func annualSeries(_ points: [FactPoint], flow: Bool) -> [AnnualValue] {
        var byYear: [Int: (filed: String, value: Double)] = [:]

        for p in points {
            guard let form = p.form, form.hasPrefix("10-K") else { continue }
            guard p.fp == "FY" else { continue }
            if flow {
                // Flow variables must cover roughly a full fiscal year,
                // not a single quarter tagged inside the annual filing.
                guard let start = p.start, let days = daysBetween(start, p.end), days > 300 else { continue }
            }
            guard let year = periodYear(of: p) else { continue }

            let filed = p.filed ?? ""
            if let existing = byYear[year] {
                if filed > existing.filed { byYear[year] = (filed, p.val) }
            } else {
                byYear[year] = (filed, p.val)
            }
        }

        return byYear.keys.sorted().map { AnnualValue(year: $0, value: byYear[$0]!.value) }
    }

    private static func periodYear(of p: FactPoint) -> Int? {
        if p.end.count >= 4, let y = Int(p.end.prefix(4)) { return y }
        return p.fy
    }

    private static func daysBetween(_ a: String, _ b: String) -> Int? {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.locale = Locale(identifier: "en_US_POSIX")
        guard let d1 = fmt.date(from: a), let d2 = fmt.date(from: b) else { return nil }
        return Calendar.current.dateComponents([.day], from: d1, to: d2).day
    }

    // MARK: - Ratios

    private static func buildRatios(_ e: Extract) -> [RatioSeries] {

        func divide(_ numerator: [AnnualValue], _ denominator: [AnnualValue]) -> [AnnualValue] {
            let denByYear = Dictionary(uniqueKeysWithValues: denominator.map { ($0.year, $0.value) })
            return numerator.compactMap { n in
                guard let d = denByYear[n.year], d != 0 else { return nil }
                return AnnualValue(year: n.year, value: n.value / d * 100)
            }
        }

        func growth(_ s: [AnnualValue]) -> [AnnualValue] {
            guard s.count >= 2 else { return [] }
            var out: [AnnualValue] = []
            for i in 1..<s.count {
                let prev = s[i - 1]
                guard prev.value != 0, s[i].year == prev.year + 1 else { continue }
                out.append(AnnualValue(year: s[i].year, value: (s[i].value - prev.value) / abs(prev.value) * 100))
            }
            return out
        }

        let all: [RatioSeries] = [
            RatioSeries(name: "ROA — net income / assets", unit: .percent, points: divide(e.netIncome, e.assets)),
            RatioSeries(name: "ROE — net income / equity", unit: .percent, points: divide(e.netIncome, e.equity)),
            RatioSeries(name: "Net margin — net income / revenue", unit: .percent, points: divide(e.netIncome, e.revenue)),
            RatioSeries(name: "Leverage — liabilities / assets", unit: .percent, points: divide(e.liabilities, e.assets)),
            RatioSeries(name: "SG&A / assets — compliance-cost proxy", unit: .percent, points: divide(e.sga, e.assets)),
            RatioSeries(name: "Sales growth (YoY)", unit: .percent, points: growth(e.revenue)),
            RatioSeries(name: "Asset growth (YoY)", unit: .percent, points: growth(e.assets))
        ]
        return all.filter { !$0.points.isEmpty }
    }
}
