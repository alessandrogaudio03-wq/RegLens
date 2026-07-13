import Foundation

// MARK: - Company directory

struct TickerEntry: Decodable {
    let cik_str: Int
    let ticker: String
    let title: String
}

struct Company: Identifiable, Hashable {
    let cik: Int
    let ticker: String
    let name: String

    var id: Int { cik }
    var paddedCIK: String { String(format: "%010d", cik) }
}

// MARK: - XBRL company facts (structured fundamentals)

struct CompanyFacts: Decodable {
    let cik: Int
    let entityName: String
    let facts: [String: [String: Concept]]
}

struct Concept: Decodable {
    let label: String?
    let units: [String: [FactPoint]]
}

struct FactPoint: Decodable {
    let start: String?
    let end: String
    let val: Double
    let fy: Int?
    let fp: String?
    let form: String?
    let filed: String?
}

// MARK: - Derived annual series & ratios

struct AnnualValue: Identifiable, Hashable {
    let year: Int
    let value: Double
    var id: Int { year }
}

struct RatioSeries: Identifiable {
    enum Unit { case percent, ratio }

    let name: String
    let unit: Unit
    let points: [AnnualValue]

    var id: String { name }
}

// MARK: - EDGAR submissions (filing index)

struct Submissions: Decodable {
    let name: String
    let filings: FilingsIndex
}

struct FilingsIndex: Decodable {
    let recent: RecentFilings
}

struct RecentFilings: Decodable {
    let accessionNumber: [String]
    let filingDate: [String]
    let form: [String]
    let primaryDocument: [String]
    let primaryDocDescription: [String]
}

struct Filing: Identifiable, Hashable {
    let accessionNumber: String
    let form: String
    let filingDate: String
    let primaryDocument: String
    let filingDescription: String
    let cik: Int

    var id: String { accessionNumber }

    var documentURL: URL? {
        let acc = accessionNumber.replacingOccurrences(of: "-", with: "")
        return URL(string: "https://www.sec.gov/Archives/edgar/data/\(cik)/\(acc)/\(primaryDocument)")
    }

    /// Forms typically associated with M&A transactions:
    /// merger proxies, tender-offer documents, and registration statements.
    var isMnARelated: Bool {
        let mnaForms = ["DEFM14A", "PREM14A", "SC 14D9", "SC TO-T", "SC TO-I", "S-4", "425"]
        let upper = form.uppercased()
        return mnaForms.contains { upper.hasPrefix($0) }
    }
}

// MARK: - Regulatory-exposure text analytics

struct AgencyMention: Identifiable, Hashable {
    let agency: String
    let acronym: String
    let count: Int
    var id: String { acronym }
}

struct RegulatoryReport {
    let source: Filing
    let totalWords: Int
    let mentions: [AgencyMention]

    var totalMentions: Int { mentions.reduce(0) { $0 + $1.count } }

    var agenciesInvolved: Int { mentions.filter { $0.count > 0 }.count }

    /// Mentions of federal agencies per 1,000 words of filing text.
    var intensityPer1kWords: Double {
        guard totalWords > 0 else { return 0 }
        return Double(totalMentions) / Double(totalWords) * 1_000
    }

    /// Dispersion of the company's regulatory footprint, computed as
    /// 1 − HHI over agency mention shares. Values near 0 mean a single
    /// regulator dominates the filing; values near 1 mean the company's
    /// disclosed regulatory exposure is spread across many agencies.
    var dispersionIndex: Double {
        guard totalMentions > 0 else { return 0 }
        let hhi = mentions.reduce(0.0) { acc, m in
            let share = Double(m.count) / Double(totalMentions)
            return acc + share * share
        }
        return 1 - hhi
    }
}

// MARK: - Fairness-opinion / conflict-of-interest scanner

struct KeywordHit: Identifiable, Hashable {
    let keyword: String
    let count: Int
    var id: String { keyword }
}

struct FairnessOpinionReport {
    let source: Filing
    let totalWords: Int
    let hits: [KeywordHit]

    var totalHits: Int { hits.reduce(0) { $0 + $1.count } }
}
