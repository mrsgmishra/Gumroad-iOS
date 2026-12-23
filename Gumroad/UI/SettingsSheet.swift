import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct SettingsSheet: View {
    @EnvironmentObject private var store: GumroadStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var priceText = ""
    @State private var isFree = false

    private struct PresetIdea: Identifiable {
        let id = UUID()
        let name: String
        let price: Double
        var label: String { "+ \(name) ($\(SalesEngine.formatPrice(price)))" }
    }

    private let ideas: [PresetIdea] = [
        PresetIdea(name: "Notion Habit OS", price: 29),
        PresetIdea(name: "Figma Wireframe Kit", price: 45),
        PresetIdea(name: "Free Font Bundle", price: 0),
        PresetIdea(name: "AI Marketing Guide", price: 14.99),
        PresetIdea(name: "Demo SaaS Boilerplate", price: 49)
    ]

    var body: some View {
        ZStack {
            GumroadColor.black.ignoresSafeArea()
            VStack(spacing: 0) {
                SheetHeader(title: "SETTINGS & PRODUCTS") { dismiss() }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        addProductCard
                        notificationCard
                        utilitiesCard
                        versionCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await store.refreshNotificationPermission()
        }
    }

    private var parsedPrice: Double {
        Double(priceText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var addProductCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "ADD NEW PRODUCT")

            TextField("", text: $name, prompt: Text("Name (e.g. SaaS Starter Kit)").foregroundStyle(GumroadColor.textSubtle))
                .font(GumroadFont.regular(14))
                .foregroundStyle(GumroadColor.textWhite)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(GumroadColor.dark))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))

            HStack(spacing: 12) {
                TextField("", text: $priceText, prompt: Text("Price ($)").foregroundStyle(GumroadColor.textSubtle))
                    .font(GumroadFont.regular(14))
                    .foregroundStyle(GumroadColor.textWhite)
                    .keyboardType(.decimalPad)
                    .disabled(isFree)
                    .opacity(isFree ? 0.4 : 1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(GumroadColor.dark))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))

                Toggle(isOn: $isFree) {
                    Text("Free ($0)")
                        .font(GumroadFont.semibold(12))
                        .foregroundStyle(GumroadColor.textMuted)
                }
                .toggleStyle(SwitchToggleStyle(tint: GumroadColor.pink))
                .fixedSize()
            }

            Button {
                let added = store.addProduct(name: name, price: parsedPrice, isFree: isFree)
                if added {
                    Haptics.success()
                    name = ""
                    priceText = ""
                    isFree = false
                }
            } label: {
                Text("ADD TO PRODUCT LIST")
            }
            .buttonStyle(PillButtonStyle(background: canAdd ? GumroadColor.pink : GumroadColor.borderLight,
                                         foreground: canAdd ? GumroadColor.textDark : GumroadColor.textSubtle))
            .disabled(!canAdd)

            VStack(alignment: .leading, spacing: 8) {
                Text("QUICK ADD PRESET EXAMPLES")
                    .font(GumroadFont.bold(10))
                    .tracking(1.2)
                    .foregroundStyle(GumroadColor.textSubtle)
                FlowLayout(spacing: 8) {
                    ForEach(ideas) { idea in
                        Button {
                            Haptics.light()
                            let isFreeIdea = idea.price <= 0
                            store.addProduct(name: idea.name, price: idea.price, isFree: isFreeIdea)
                        } label: {
                            Text(idea.label)
                                .font(GumroadFont.semibold(11))
                                .foregroundStyle(GumroadColor.pink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(GumroadColor.pink.opacity(0.1)))
                                .overlay(Capsule().stroke(GumroadColor.pink.opacity(0.4), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .cardStyle(radius: 18, padding: 16)
    }

    private var notificationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "NOTIFICATION HUB")
            HStack(spacing: 10) {
                Image(systemName: store.notificationsAuthorized ? "checkmark.circle.fill" : "bell.badge.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(store.notificationsAuthorized ? GumroadColor.green : GumroadColor.yellow)
                Text("Enable Notifications")
                    .font(GumroadFont.bold(14))
                    .foregroundStyle(GumroadColor.textWhite)
                Spacer()
                Text(store.notificationsAuthorized ? "Enabled" : (store.notificationsDenied ? "Denied" : "Off"))
                    .font(GumroadFont.semibold(11))
                    .foregroundStyle(store.notificationsAuthorized ? GumroadColor.green : GumroadColor.textSubtle)
            }
            Text("Tap to grant permission so sales alerts appear in system tray.")
                .font(GumroadFont.medium(12))
                .foregroundStyle(GumroadColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            if !store.notificationsAuthorized {
                Button {
                    Task {
                        if store.notificationsDenied {
                            openSystemSettings()
                        } else {
                            await store.requestNotificationPermission()
                        }
                    }
                } label: {
                    Text(store.notificationsDenied ? "Open Settings" : "Allow Notifications")
                }
                .buttonStyle(PillButtonStyle(background: GumroadColor.yellow, foreground: GumroadColor.textDark))
            }
        }
        .cardStyle(radius: 18, padding: 16)
    }

    private func openSystemSettings() {
        #if canImport(UIKit)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    private var utilitiesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "UTILITIES & ACTIONS")
            Button {
                Haptics.light()
                store.fireInstantTestForFirstProductOrDemo()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                    Text("Test Alert Now")
                }
            }
            .buttonStyle(PillButtonStyle(background: GumroadColor.pink, foreground: GumroadColor.textDark))

            HStack(spacing: 10) {
                Button("Clear History") {
                    Haptics.light()
                    store.clearHistory()
                }
                .buttonStyle(OutlinePillButtonStyle(tint: GumroadColor.yellow, border: GumroadColor.yellow.opacity(0.4)))

                Button("Cancel All") {
                    Haptics.light()
                    store.cancelAllSchedules()
                }
                .buttonStyle(OutlinePillButtonStyle(tint: GumroadColor.pink, border: GumroadColor.pink.opacity(0.4)))
            }
        }
        .cardStyle(radius: 18, padding: 16)
    }

    private var versionCard: some View {
        HStack {
            Text("VERSION")
                .font(GumroadFont.bold(10))
                .tracking(1.4)
                .foregroundStyle(GumroadColor.textSubtle)
            Spacer()
            Text("1.0")
                .font(GumroadFont.mono(12))
                .foregroundStyle(GumroadColor.textMuted)
        }
        .cardStyle(radius: 14, padding: 14)
    }
}

// MARK: - Simple wrapping layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            totalWidth = max(totalWidth, x - spacing)
        }
        return CGSize(width: min(totalWidth, maxWidth == .infinity ? totalWidth : maxWidth),
                      height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
