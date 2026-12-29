// SPDX-License-Identifier: GPL-3.0-only
// AboutView.swift - About screen ported from AboutActivity.kt & activity_about.xml

import SwiftUI
import OpenCalcCore

struct AboutView: View {
    @Environment(\.themePalette) private var palette
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    @State private var clickAppVersionCount = 0
    @State private var showEasterEgg = false

    private let appVersion = "1.0.0"
    private let buildNumber = "1"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("HELP US")
                    linkRow(
                        icon: "character.book.closed",
                        title: "Translate",
                        url: "https://hosted.weblate.org/engage/opencalc/"
                    )
                    linkRow(
                        icon: "star",
                        title: "Rate this app",
                        url: "https://play.google.com/store/apps/details?id=com.darkempire78.opencalculator"
                    )

                    Divider().padding(.vertical, 6)

                    sectionTitle("SOCIAL")
                    linkRow(
                        icon: "chevron.left.forwardslash.chevron.right",
                        title: "GitHub",
                        url: "https://github.com/Darkempire78/OpenCalc"
                    )
                    linkRow(
                        icon: "bubble.left.and.bubble.right",
                        title: "Discord",
                        url: "https://discord.com/invite/sPvJmY7mcV"
                    )

                    Divider().padding(.vertical, 6)

                    sectionTitle("APP INFO")
                    linkRow(
                        icon: "doc.text",
                        title: "License GPL 3.0",
                        url: "https://github.com/Darkempire78/OpenCalc/blob/main/LICENSE"
                    )
                    linkRow(
                        icon: "hand.raised",
                        title: "Privacy policy",
                        url: "https://gist.githubusercontent.com/clementwzk/1688314e8b75d5d32ac0503a97ec77a0/raw/2dcc4cf13f9755405e486e51e4658626c289986a/OpenCalc%2520Privacy%2520Policy.md"
                    )
                    Button {
                        clickAppVersionCount += 1
                        if clickAppVersionCount > 3 {
                            showEasterEgg = true
                            clickAppVersionCount = 0
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 20))
                                .foregroundColor(palette.textPrimary)
                                .frame(width: 26)
                            Text("Version \(appVersion) (\(buildNumber))")
                                .font(.system(size: 18))
                                .foregroundColor(palette.textPrimary)
                        }
                        .padding(.vertical, 10)
                    }
                    .accessibilityIdentifier("about_version")

                    Divider().padding(.vertical, 6)

                    Text("Made with ❤️ in France")
                        .font(.system(size: 16))
                        .foregroundColor(palette.textSecondary)
                        .padding(.top, 8)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Text("Native iOS port of OpenCalc (clementwzk/OpenCalc, commit 0584d61)")
                        .font(.caption)
                        .foregroundColor(palette.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .background(palette.background)
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        dismiss()
                    }
                    .accessibilityIdentifier("about_back")
                }
            }
            .alert("Thanks for using OpenCalc ❤️", isPresented: $showEasterEgg) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(palette.textCategory)
            .padding(.horizontal, 40)
            .padding(.top, 8)
    }

    private func linkRow(icon: String, title: String, url: String) -> some View {
        Button {
            if let link = URL(string: url) {
                openURL(link)
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(palette.textPrimary)
                    .frame(width: 26)
                Text(title)
                    .font(.system(size: 18))
                    .foregroundColor(palette.textPrimary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundColor(palette.textTertiary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityIdentifier("about_link_\(title.replacingOccurrences(of: " ", with: "_").lowercased())")
    }
}

struct DonationView: View {
    @Environment(\.themePalette) private var palette
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Support OpenCalc Development")
                    .font(.headline)
                    .foregroundColor(palette.textPrimary)
                    .padding(.top, 16)

                donationButton(title: "PayPal", icon: "dollarsign.circle.fill", url: "https://www.paypal.me/ImDarkempire")
                donationButton(title: "Buy Me a Coffee", icon: "cup.and.saucer.fill", url: "https://www.buymeacoffee.com/darkempire78")
                donationButton(title: "GitHub Sponsors", icon: "heart.circle.fill", url: "https://github.com/sponsors/Darkempire78")

                Spacer()

                Button("Close") {
                    dismiss()
                }
                .font(.headline)
                .foregroundColor(palette.buttonSymbol)
                .padding(.bottom, 20)
                .accessibilityIdentifier("donation_close")
            }
            .padding(.horizontal, 24)
            .background(palette.background)
            .navigationTitle("Support Us")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func donationButton(title: String, icon: String, url: String) -> some View {
        Button {
            if let link = URL(string: url) {
                openURL(link)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
            }
            .foregroundColor(palette.textPrimary)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(palette.foreground)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}
