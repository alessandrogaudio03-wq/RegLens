# Methodology notes

RegLens is a small tool, but each of its measures is grounded in the recent empirical accounting and finance literature. This note explains how every number on screen is constructed, and what it can and cannot tell you.

## 1. Annual series from XBRL

Source: `https://data.sec.gov/api/xbrl/companyfacts/CIK##########.json`.

For each concept (e.g., `Assets`, `NetIncomeLoss`, `SellingGeneralAndAdministrativeExpense`) RegLens keeps only data points that (a) come from a 10-K, (b) are tagged as fiscal-year (`fp = "FY"`), and — for flow variables — (c) cover a period longer than 300 days, so that quarterly figures embedded in annual filings are excluded. When the same fiscal year appears in multiple filings (restatements, amendments), the value from the most recently filed document wins. Because firms tag revenue under different US-GAAP concepts over time, RegLens tries an ordered list of tags and keeps the first that produces a usable series.

**Caveat.** XBRL tagging is imperfect and varies across firms and years. Series may have gaps, and a missing concept (e.g., `Liabilities` for some banks) simply removes the affected ratio from the panel.

## 2. Ratio panel

The ratios mirror the outcome variables that recur in empirical work on regulation and firm performance: return on assets, return on equity, net margin, leverage, and year-over-year sales and asset growth. **SG&A / assets** is included deliberately: it is the standard proxy for administrative and compliance costs, and recent research on regulatory fragmentation (Kalmenovitz, Lowry & Volkova, *The Journal of Finance*, 2025) finds that firms facing more fragmented regulation exhibit higher SG&A intensity together with lower profitability and growth. RegLens shows the cost proxy and the exposure measure side by side so users can eyeball that relationship for any firm.

## 3. Regulatory-exposure scanner

Source: the primary document of the firm's most recent 10-K, converted to plain text.

RegLens counts word-bounded mentions of ~30 U.S. federal agencies. Full agency names are matched case-insensitively; acronyms are matched case-sensitively (so "sec" inside a word never counts, while "SEC" does). Acronyms prone to false positives in filings (e.g., "DOT", "ITC", "CMS", "IRS" is kept but "Fed" is not) are matched by full name only where ambiguity is material. From the counts, two statistics follow:

- **Intensity** = total agency mentions ÷ total words × 1,000. A crude measure of how much of the annual report is about regulators at all.
- **Dispersion index** = 1 − Σᵢ sᵢ², where sᵢ is agency *i*'s share of total mentions. This is one minus a Herfindahl–Hirschman index. The construction follows the validation measure used in the fragmentation literature, which computes exactly this kind of 1 − HHI statistic over the agencies a firm mentions in its 10-K, as a firm-level check on Federal-Register-based fragmentation measures.

**Caveats.** Mentions in a 10-K reflect what the firm chooses to disclose, not the full set of regulators with jurisdiction over it; firms may omit relevant agencies or boilerplate-mention irrelevant ones. A full name immediately followed by its acronym ("Securities and Exchange Commission (SEC)") counts twice; this inflates levels but barely affects shares, and thus the dispersion index. The measure is a proxy, useful for comparison across firms and over time, not a legal mapping of jurisdiction.

## 4. Fairness-opinion / conflict-of-interest scanner

Source: any filing the user selects; merger proxies (DEFM14A, PREM14A) and tender-offer documents (SC 14D9, SC TO-T) are the natural targets.

The scanner counts occurrences of the disclosure language at the center of the M&A accounting literature: "fairness opinion", "conflict(s) of interest", "financial advisor(s)", "engagement letter", "contingent fee", "success fee", "material relationship", "appraisal rights", and the two workhorse valuation techniques, "discounted cash flow" and "comparable companies". The choice of terms reflects two strands of research: work on strategic fairness-opinion valuations under litigation risk (Imperatore, Pündrich, Verdi & Yost, *Journal of Accounting and Economics*, 2024), and work on how the SEC and FINRA jointly shape the quality of conflict-of-interest disclosure by fairness-opinion providers.

**Caveat.** Keyword counts measure the *presence and salience* of this language, not its quality. Two proxies with the same counts can differ enormously in how specific and informative their COI disclosure actually is — measuring that requires manual coding or more sophisticated NLP, which is on the roadmap.

## References (conceptual grounding)

- Kalmenovitz, J., Lowry, M., & Volkova, E. (2025). Regulatory Fragmentation. *The Journal of Finance*, 80(2).
- Imperatore, C., Pündrich, G., Verdi, R. S., & Yost, B. P. (2024). Litigation risk and strategic M&A valuations. *Journal of Accounting and Economics*, 78.
- The broader literature on multi-regulator disclosure regimes and SEC/FINRA interaction in fairness-opinion oversight.
