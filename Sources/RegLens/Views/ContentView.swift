import SwiftUI

struct ContentView: View {
    @EnvironmentObject var model: AppViewModel

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 250, ideal: 290, max: 360)
        } detail: {
            if let company = model.selectedCompany {
                CompanyDetailView(company: company)
            } else {
                EmptyStateView()
            }
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject var model: AppViewModel

    var body: some View {
        VStack(spacing: 0) {
            TextField("Ticker or company name", text: $model.searchText)
                .textFieldStyle(.roundedBorder)
                .padding(12)
                .onChange(of: model.searchText) { _ in
                    model.searchTextChanged()
                }

            if model.isSearching {
                ProgressView()
                    .controlSize(.small)
                    .padding(.bottom, 8)
            }

            List(model.searchResults) { company in
                Button {
                    model.select(company)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(company.ticker)
                            .font(.system(.body, design: .monospaced).weight(.semibold))
                        Text(company.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(
                    model.selectedCompany?.cik == company.cik
                        ? Color.accentColor.opacity(0.15)
                        : Color.clear
                )
            }
            .listStyle(.sidebar)

            Divider()
            Text("Data: SEC EDGAR · free & key-less")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(8)
        }
        .navigationTitle("RegLens")
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "building.columns")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("Search for a U.S. public company")
                .font(.title3.weight(.semibold))
            Text("RegLens pulls fundamentals and filings straight from SEC EDGAR,\nthen layers regulatory-exposure text analytics on top.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct CompanyDetailView: View {
    @EnvironmentObject var model: AppViewModel
    let company: Company

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Fundamentals", systemImage: "chart.xyaxis.line") }
            RegulatoryView()
                .tabItem { Label("Regulatory exposure", systemImage: "text.magnifyingglass") }
            FilingsView()
                .tabItem { Label("Filings & M&A", systemImage: "doc.text") }
        }
        .padding(.top, 2)
        .navigationTitle("\(company.ticker) — \(company.name)")
    }
}
