import Foundation

enum EdgarError: LocalizedError {
    case badURL
    case badResponse(Int)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "Could not build a valid SEC EDGAR URL."
        case .badResponse(let code):
            return "SEC EDGAR returned HTTP \(code). EDGAR rate-limits heavy traffic — wait a few seconds and try again."
        case .decoding(let what):
            return "Could not parse \(what) returned by SEC EDGAR."
        }
    }
}

/// Minimal async client for the free, key-less SEC EDGAR APIs.
///
/// The SEC asks all automated tools to identify themselves with a
/// descriptive `User-Agent` including a contact address. Change the
/// value below to your own name and email before publishing/using.
actor EdgarClient {

    static let shared = EdgarClient()

    /// ⚠️ Replace with your own contact details (SEC fair-access policy).
    static let userAgent = "RegLens open-source research tool (contact: alessandro.gaudio2@studbocconi.it)"

    private var directoryCache: [Company]?

    private init() {}

    // MARK: - Low-level request

    private func fetch(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw EdgarError.badResponse(http.statusCode)
        }
        return data
    }

    // MARK: - Company directory & search

    func companyDirectory() async throws -> [Company] {
        if let cached = directoryCache { return cached }
        guard let url = URL(string: "https://www.sec.gov/files/company_tickers.json") else {
            throw EdgarError.badURL
        }
        let data = try await fetch(url)
        guard let raw = try? JSONDecoder().decode([String: TickerEntry].self, from: data) else {
            throw EdgarError.decoding("the company ticker directory")
        }
        let companies = raw.values.map { Company(cik: $0.cik_str, ticker: $0.ticker, name: $0.title) }
        directoryCache = companies
        return companies
    }

    func search(_ query: String) async throws -> [Company] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        let all = try await companyDirectory()

        let exactTicker  = all.filter { $0.ticker.lowercased() == q }
        let tickerPrefix = all.filter { $0.ticker.lowercased().hasPrefix(q) && $0.ticker.lowercased() != q }
        let nameMatch    = all.filter { $0.name.lowercased().contains(q) && !$0.ticker.lowercased().hasPrefix(q) }

        return Array((exactTicker + tickerPrefix + nameMatch).prefix(25))
    }

    // MARK: - Structured fundamentals (XBRL)

    func companyFacts(for company: Company) async throws -> CompanyFacts {
        guard let url = URL(string: "https://data.sec.gov/api/xbrl/companyfacts/CIK\(company.paddedCIK).json") else {
            throw EdgarError.badURL
        }
        let data = try await fetch(url)
        do {
            return try JSONDecoder().decode(CompanyFacts.self, from: data)
        } catch {
            throw EdgarError.decoding("XBRL company facts")
        }
    }

    // MARK: - Filing index & documents

    func recentFilings(for company: Company, limit: Int = 80) async throws -> [Filing] {
        guard let url = URL(string: "https://data.sec.gov/submissions/CIK\(company.paddedCIK).json") else {
            throw EdgarError.badURL
        }
        let data = try await fetch(url)
        guard let subs = try? JSONDecoder().decode(Submissions.self, from: data) else {
            throw EdgarError.decoding("the filing index")
        }
        let r = subs.filings.recent
        let n = min(limit, r.form.count, r.accessionNumber.count, r.filingDate.count, r.primaryDocument.count)

        var filings: [Filing] = []
        filings.reserveCapacity(n)
        for i in 0..<n {
            filings.append(
                Filing(
                    accessionNumber: r.accessionNumber[i],
                    form: r.form[i],
                    filingDate: r.filingDate[i],
                    primaryDocument: r.primaryDocument[i],
                    filingDescription: i < r.primaryDocDescription.count ? r.primaryDocDescription[i] : "",
                    cik: company.cik
                )
            )
        }
        return filings
    }

    /// Downloads a filing's primary document and returns it as plain text.
    func filingText(_ filing: Filing) async throws -> String {
        guard let url = filing.documentURL else { throw EdgarError.badURL }
        let data = try await fetch(url)
        let html = String(decoding: data, as: UTF8.self)
        return HTMLStripper.plainText(from: html)
    }
}

/// Very small HTML → plain-text converter, good enough for keyword counting.
enum HTMLStripper {
    static func plainText(from html: String) -> String {
        var text = html
        for pattern in ["(?is)<script.*?</script>", "(?is)<style.*?</style>", "(?is)<!--.*?-->"] {
            text = text.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
        }
        text = text.replacingOccurrences(of: "(?i)<br[^>]*>|</p>|</div>|</tr>", with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)

        let entities: [String: String] = [
            "&amp;": "&", "&nbsp;": " ", "&lt;": "<", "&gt;": ">", "&quot;": "\"",
            "&#39;": "'", "&#8217;": "'", "&#8216;": "'",
            "&#8220;": "\"", "&#8221;": "\"", "&#8211;": "-", "&#8212;": "-"
        ]
        for (entity, replacement) in entities {
            text = text.replacingOccurrences(of: entity, with: replacement)
        }
        text = text.replacingOccurrences(of: "[ \\t]+", with: " ", options: .regularExpression)
        return text
    }
}
