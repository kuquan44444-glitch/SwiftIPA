import SwiftUI

struct StatusBadge: View {
    enum Style {
        case tinted
        case plain
    }

    let text: String
    let color: Color
    var style: Style = .tinted

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, style == .tinted ? 7 : 0)
            .padding(.vertical, 2)
            .background(style == .tinted ? color.opacity(0.14) : .clear)
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct CertificateHealthBadge: View {
    let health: CertificateHealth

    var body: some View {
        switch health {
        case .valid:
            StatusBadge(text: SILanguage.text("Valid"), color: SIColor.success)
        case .expiringSoon:
            StatusBadge(text: SILanguage.text("Expiring soon"), color: SIColor.warning)
        case .expired:
            StatusBadge(text: SILanguage.text("Expired"), color: SIColor.danger)
        case .revoked:
            StatusBadge(text: SILanguage.text("Revoked"), color: SIColor.danger)
        case .unknown:
            StatusBadge(text: SILanguage.text("Unknown"), color: SIColor.textSecondary)
        }
    }
}
