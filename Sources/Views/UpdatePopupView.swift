import SwiftUI
import UIKit

/// Modal shown over the app when a newer release exists on GitHub.
struct UpdatePopupView: View {
    let update: AppUpdate
    let onDismiss: () -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.68)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                GlowCard(padding: 20) {
                    VStack(alignment: .leading, spacing: 14) {
                        header

                        Text("You're on version \(update.currentVersion). A newer version of Veyra is on GitHub with the latest fixes and features — download it there and sign it with your Apple developer account as usual.")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(Color.vTextSecondary)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            versionChip(label: "Installed", value: update.currentVersion, tint: .vTextSecondary)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.vTextTertiary)
                            versionChip(label: "Latest", value: update.version, tint: .vLilac)
                        }

                        Button {
                            openOnGitHub()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right.square")
                                Text("Get the Update on GitHub")
                            }
                        }
                        .buttonStyle(PrimaryGlowButtonStyle())

                        HStack(spacing: 10) {
                            Button {
                                onDismiss()
                            } label: {
                                Text("Later")
                            }
                            .buttonStyle(SecondaryButtonStyle())

                            Button {
                                onSkip()
                            } label: {
                                Text("Skip This Version")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }

                        Text("Opens GitHub in Safari to download \(downloadLabel).")
                            .font(.system(size: 10.5, weight: .regular))
                            .foregroundStyle(Color.vTextTertiary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
            .padding(.horizontal, 22)
            .frame(maxWidth: 430)
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.vPurple.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.vLilac)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("UPDATE AVAILABLE")
                    .font(.system(size: 10, weight: .semibold))
                    .kerning(1.4)
                    .foregroundStyle(Color.vLilac)
                Text("Veyra \(update.version) is out")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(Color.vText)
            }
            Spacer(minLength: 0)
        }
    }

    private func versionChip(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .kerning(1.1)
                .foregroundStyle(Color.vTextTertiary)
            Text(value)
                .font(.system(size: 14, weight: .bold).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
    }

    private var downloadLabel: String {
        if let url = update.downloadURL {
            return url.lastPathComponent
        }
        return "the latest release"
    }

    private func openOnGitHub() {
        // Prefer the direct IPA asset on GitHub (Safari starts the download); otherwise the release page.
        let url = update.downloadURL ?? update.releasePageURL
        UIApplication.shared.open(url)
        onDismiss()
    }
}
