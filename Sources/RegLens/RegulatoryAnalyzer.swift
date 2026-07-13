import Foundation

/// Text analytics inspired by the recent accounting & finance literature on
/// regulatory fragmentation and multi-regulator disclosure regimes.
///
/// Two tools:
/// 1. `analyze(text:filing:)` scans an annual report for mentions of U.S.
///    federal agencies and computes a fragmentation-style dispersion index
///    (1 − HHI over agency mention shares).
/// 2. `scanFairnessOpinion(text:filing:)` counts fairness-opinion and
///    conflict-of-interest disclosure language in M&A filings.
enum RegulatoryAnalyzer {

    struct Agency {
        let acronym: String
        let name: String
        /// Matched case-insensitively.
        let namePatterns: [String]
        /// Matched case-sensitively (word-bounded) to avoid false positives.
        let acronymPatterns: [String]
    }

    static let agencies: [Agency] = [
        Agency(acronym: "SEC",   name: "Securities and Exchange Commission",
               namePatterns: ["securities and exchange commission"], acronymPatterns: ["SEC"]),
        Agency(acronym: "FINRA", name: "Financial Industry Regulatory Authority",
               namePatterns: ["financial industry regulatory authority"], acronymPatterns: ["FINRA"]),
        Agency(acronym: "FRB",   name: "Federal Reserve",
               namePatterns: ["federal reserve"], acronymPatterns: []),
        Agency(acronym: "FDIC",  name: "Federal Deposit Insurance Corporation",
               namePatterns: ["federal deposit insurance corporation"], acronymPatterns: ["FDIC"]),
        Agency(acronym: "OCC",   name: "Office of the Comptroller of the Currency",
               namePatterns: ["office of the comptroller of the currency"], acronymPatterns: ["OCC"]),
        Agency(acronym: "CFPB",  name: "Consumer Financial Protection Bureau",
               namePatterns: ["consumer financial protection bureau"], acronymPatterns: ["CFPB"]),
        Agency(acronym: "CFTC",  name: "Commodity Futures Trading Commission",
               namePatterns: ["commodity futures trading commission"], acronymPatterns: ["CFTC"]),
        Agency(acronym: "TREAS", name: "Department of the Treasury",
               namePatterns: ["department of the treasury", "u.s. treasury"], acronymPatterns: []),
        Agency(acronym: "IRS",   name: "Internal Revenue Service",
               namePatterns: ["internal revenue service"], acronymPatterns: ["IRS"]),
        Agency(acronym: "PCAOB", name: "Public Company Accounting Oversight Board",
               namePatterns: ["public company accounting oversight board"], acronymPatterns: ["PCAOB"]),
        Agency(acronym: "DOJ",   name: "Department of Justice",
               namePatterns: ["department of justice", "justice department"], acronymPatterns: ["DOJ"]),
        Agency(acronym: "FTC",   name: "Federal Trade Commission",
               namePatterns: ["federal trade commission"], acronymPatterns: ["FTC"]),
        Agency(acronym: "FDA",   name: "Food and Drug Administration",
               namePatterns: ["food and drug administration"], acronymPatterns: ["FDA"]),
        Agency(acronym: "EPA",   name: "Environmental Protection Agency",
               namePatterns: ["environmental protection agency"], acronymPatterns: ["EPA"]),
        Agency(acronym: "OSHA",  name: "Occupational Safety and Health Administration",
               namePatterns: ["occupational safety and health administration"], acronymPatterns: ["OSHA"]),
        Agency(acronym: "DOL",   name: "Department of Labor",
               namePatterns: ["department of labor"], acronymPatterns: []),
        Agency(acronym: "NLRB",  name: "National Labor Relations Board",
               namePatterns: ["national labor relations board"], acronymPatterns: ["NLRB"]),
        Agency(acronym: "EEOC",  name: "Equal Employment Opportunity Commission",
               namePatterns: ["equal employment opportunity commission"], acronymPatterns: ["EEOC"]),
        Agency(acronym: "HHS",   name: "Department of Health and Human Services",
               namePatterns: ["department of health and human services"], acronymPatterns: ["HHS"]),
        Agency(acronym: "CMS",   name: "Centers for Medicare & Medicaid Services",
               namePatterns: ["centers for medicare"], acronymPatterns: []),
        Agency(acronym: "FCC",   name: "Federal Communications Commission",
               namePatterns: ["federal communications commission"], acronymPatterns: ["FCC"]),
        Agency(acronym: "FAA",   name: "Federal Aviation Administration",
               namePatterns: ["federal aviation administration"], acronymPatterns: ["FAA"]),
        Agency(acronym: "DOT",   name: "Department of Transportation",
               namePatterns: ["department of transportation"], acronymPatterns: []),
        Agency(acronym: "NHTSA", name: "National Highway Traffic Safety Administration",
               namePatterns: ["national highway traffic safety administration"], acronymPatterns: ["NHTSA"]),
        Agency(acronym: "FERC",  name: "Federal Energy Regulatory Commission",
               namePatterns: ["federal energy regulatory commission"], acronymPatterns: ["FERC"]),
        Agency(acronym: "DOE",   name: "Department of Energy",
               namePatterns: ["department of energy"], acronymPatterns: []),
        Agency(acronym: "USDA",  name: "Department of Agriculture",
               namePatterns: ["department of agriculture"], acronymPatterns: ["USDA"]),
        Agency(acronym: "DHS",   name: "Department of Homeland Security",
               namePatterns: ["department of homeland security"], acronymPatterns: []),
        Agency(acronym: "OFAC",  name: "Office of Foreign Assets Control",
               namePatterns: ["office of foreign assets control"], acronymPatterns: ["OFAC"]),
        Agency(acronym: "USITC", name: "International Trade Commission",
               namePatterns: ["international trade commission"], acronymPatterns: [])
    ]

    /// Disclosure language studied in the M&A fairness-opinion literature.
    static let fairnessOpinionKeywords: [String] = [
        "fairness opinion",
        "conflict of interest",
        "conflicts of interest",
        "financial advisor",
        "financial advisors",
        "engagement letter",
        "contingent fee",
        "success fee",
        "material relationship",
        "appraisal rights",
        "discounted cash flow",
        "comparable companies"
    ]

    // MARK: - Public API

    static func analyze(text: String, filing: Filing) -> RegulatoryReport {
        let words = wordCount(of: text)

        var mentions: [AgencyMention] = []
        for agency in agencies {
            var count = 0
            for pattern in agency.namePatterns {
                count += occurrences(of: pattern, in: text, caseInsensitive: true)
            }
            for pattern in agency.acronymPatterns {
                count += occurrences(of: pattern, in: text, caseInsensitive: false)
            }
            if count > 0 {
                mentions.append(AgencyMention(agency: agency.name, acronym: agency.acronym, count: count))
            }
        }
        mentions.sort { $0.count > $1.count }
        return RegulatoryReport(source: filing, totalWords: words, mentions: mentions)
    }

    static func scanFairnessOpinion(text: String, filing: Filing) -> FairnessOpinionReport {
        let words = wordCount(of: text)

        var hits: [KeywordHit] = []
        for keyword in fairnessOpinionKeywords {
            let count = occurrences(of: keyword, in: text, caseInsensitive: true)
            if count > 0 {
                hits.append(KeywordHit(keyword: keyword, count: count))
            }
        }
        hits.sort { $0.count > $1.count }
        return FairnessOpinionReport(source: filing, totalWords: words, hits: hits)
    }

    // MARK: - Helpers

    private static func wordCount(of text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace }).count
    }

    /// Counts word-bounded occurrences of `phrase` in `text`.
    private static func occurrences(of phrase: String, in text: String, caseInsensitive: Bool) -> Int {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        let pattern = "(?<![A-Za-z])" + escaped + "(?![A-Za-z])"
        let options: NSRegularExpression.Options = caseInsensitive ? [.caseInsensitive] : []
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return 0 }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.numberOfMatches(in: text, options: [], range: range)
    }
}
