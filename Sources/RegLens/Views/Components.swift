import SwiftUI
import AppKit

enum Format {
    static func abbreviated(_ value: Double) -> String {
        let absValue = abs(value)
        let sign = value < 0 ? "-" : ""
        switch absValue {
        case 1_000_000_000_000...:
            return String(format: "%@%.2fT", sign, absValue / 1_000_000_000_000)
        case 1_000_000_000...:
            return String(format: "%@%.2fB", sign, absValue / 1_000_000_000)
        case 1_000_000...:
            return String(format: "%@%.1fM", sign, absValue / 1_000_000)
        case 1_000...:
            return String(format: "%@%.1fK", sign, absValue / 1_000)
        default:
            return String(format: "%@%.0f", sign, absValue)
        }
    }

    static func percent(_ value: Double) -> String {
        String(format: "%.1f%%", value)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .kerning(0.6)
            Text(value)
                .font(.system(.title2, design: .monospaced).weight(.semibold))
            if let caption {
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.06))
        )
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.headline)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.primary.opacity(0.06))
            )
    }
}

extension View {
    func card() -> some View { modifier(CardBackground()) }
}
