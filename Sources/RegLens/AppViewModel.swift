import Foundation
import SwiftUI

@MainActor
final class AppViewModel: ObservableObject {

    // Search
    @Published var searchText: String = ""
    @Published var searchResults: [Company] = []
    @Published var isSearching = false

    // Selection
    @Published var selectedCompany: Company?

    // Fundamentals
    @Published var extract: FundamentalsEngine.Extract?
    @Published var isLoadingFundamentals = false

    // Filings
    @Published var filings: [Filing] = []
    @Published var isLoadingFilings = false

    // Regulatory-exposure analysis
    @Published var regulatoryReport: RegulatoryReport?
    @Published var isAnalyzingRegulatory = false

    // Fairness-opinion scan
    @Published var fairnessReport: FairnessOpinionReport?
    @Published var isScanningFiling = false

    // Errors
    @Published var errorMessage: String?

    private var searchTask: Task<Void, Never>?

    // MARK: - Search

    func searchTextChanged() {
        searchTask?.cancel()
        let query = searchText
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000) // debounce
            guard let self, !Task.isCancelled else { return }
            await self.runSearch(query)
        }
    }

    private func runSearch(_ query: String) async {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            searchResults = []
            return
        }
        isSearching = true
        defer { isSearching = false }
        do {
            searchResults = try await EdgarClient.shared.search(query)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Company selection

    func select(_ company: Company) {
        guard company != selectedCompany else { return }
        selectedCompany = company
        extract = nil
        filings = []
        regulatoryReport = nil
        fairnessReport = nil
        Task { await loadCompany(company) }
    }

    private func loadCompany(_ company: Company) async {
        isLoadingFundamentals = true
        isLoadingFilings = true

        do {
            let facts = try await EdgarClient.shared.companyFacts(for: company)
            if selectedCompany == company {
                extract = FundamentalsEngine.extract(from: facts)
            }
        } catch {
            if selectedCompany == company {
                errorMessage = "Could not load XBRL fundamentals for \(company.ticker): \(error.localizedDescription)"
            }
        }
        isLoadingFundamentals = false

        do {
            let recent = try await EdgarClient.shared.recentFilings(for: company)
            if selectedCompany == company {
                filings = recent
            }
        } catch {
            if selectedCompany == company {
                errorMessage = "Could not load the filing index for \(company.ticker): \(error.localizedDescription)"
            }
        }
        isLoadingFilings = false
    }

    // MARK: - Regulatory-exposure analysis

    func analyzeRegulatoryExposure() {
        guard let company = selectedCompany else { return }
        guard let tenK = filings.first(where: { $0.form == "10-K" }) else {
            errorMessage = "No recent 10-K found for \(company.ticker) in the loaded filing index."
            return
        }
        isAnalyzingRegulatory = true
        regulatoryReport = nil
        Task {
            defer { isAnalyzingRegulatory = false }
            do {
                let text = try await EdgarClient.shared.filingText(tenK)
                if selectedCompany == company {
                    regulatoryReport = RegulatoryAnalyzer.analyze(text: text, filing: tenK)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Fairness-opinion scan

    func scanFiling(_ filing: Filing) {
        isScanningFiling = true
        fairnessReport = nil
        Task {
            defer { isScanningFiling = false }
            do {
                let text = try await EdgarClient.shared.filingText(filing)
                fairnessReport = RegulatoryAnalyzer.scanFairnessOpinion(text: text, filing: filing)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
