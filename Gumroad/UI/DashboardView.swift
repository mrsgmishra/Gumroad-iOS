import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct DashboardView: View {
    @EnvironmentObject private var store: GumroadStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var showSettings = false
    @State private var showQueue = false
    @State private var showHistory = false
    @State private var showTimePicker = false
    @State private var productPendingDelete: Product?

    private var deleteAlertBinding: Binding<Bool> {
        Binding(get: { productPendingDelete != nil },
                set: { if !$0 { productPendingDelete = nil } })
    }

    var body: some View {
        ZStack(alignment: .top) {
            GumroadColor.black.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if !store.notificationsAuthorized {
                            permissionBanner
                        }
                        statsRow
                        TimeSelectController(store: store) {
                            showTimePicker = true
                        }
                        scheduledProductsButton
                        vaultSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                }
            }

            if let message = store.bannerMessage {
                BannerView(message: message) {
                    store.dismissBanner()
                }
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(10)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await store.refreshNotificationPermission()
            store.reconcile()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                store.reconcile()
                Task { await store.refreshNotificationPermission() }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showQueue) {
            ScheduleQueueSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showHistory) {
            SalesHistorySheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showTimePicker) {
            CustomTimePickerDialog()
                .environmentObject(store)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Product", isPresented: deleteAlertBinding) {
            Button("Cancel", role: .cancel) { productPendingDelete = nil }
            Button("Delete Product", role: .destructive) {
                if let product = productPendingDelete {
                    store.deleteProduct(product)
                }
                productPendingDelete = nil
            }
        } message: {
            Text(productPendingDelete.map { "Remove \($0.name) from your product vault?" } ?? "")
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            Image("Logo")
                .resizable()
                .scaledToFill()
                .frame(width: 34, height: 34)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(GumroadColor.border, lineWidth: 1)
                )
            VStack(alignment: .leading, spacing: 1) {
                Text("GUMROAD")
                    .font(GumroadFont.bold(18))
                    .tracking(2.2)
                    .foregroundStyle(GumroadColor.textWhite)
                Text("SALES SIMULATOR")
                    .font(GumroadFont.semibold(8))
                    .tracking(1.6)
                    .foregroundStyle(GumroadColor.pink)
            }
            Spacer()
            Button {
                showHistory = true
            } label: {
                topBarIcon("clock.arrow.circlepath")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Sales History")

            Button {
                showQueue = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    topBarIcon("bell.badge")
                    if !store.pendingSchedules.isEmpty {
                        Text("\(store.pendingSchedules.count)")
                            .font(GumroadFont.bold(9))
                            .foregroundStyle(GumroadColor.textDark)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(GumroadColor.pink))
                            .offset(x: 6, y: -6)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Scheduled Products")

            Button {
                showSettings = true
            } label: {
                topBarIcon("gearshape")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(GumroadColor.black)
        .overlay(alignment: .bottom) {
            Rectangle().fill(GumroadColor.border).frame(height: 1)
        }
    }

    private func topBarIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(GumroadColor.textWhite)
            .frame(width: 36, height: 36)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(GumroadColor.cardElevated))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))
    }

    // MARK: - Permission banner

    private var permissionBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(GumroadColor.yellow)
                Text("Enable Notifications")
                    .font(GumroadFont.bold(14))
                    .foregroundStyle(GumroadColor.textWhite)
                Spacer()
            }
            Text("Tap to grant permission so sales alerts appear in system tray.")
                .font(GumroadFont.medium(12))
                .foregroundStyle(GumroadColor.textMuted)
                .fixedSize(horizontal: false, vertical: true)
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
        .cardStyle(radius: 16, padding: 14, border: GumroadColor.yellow.opacity(0.4))
    }

    private func openSystemSettings() {
        #if canImport(UIKit)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    // MARK: - Stats

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatCard(label: "TOTAL SIMULATED",
                     value: "$" + SalesEngine.formatPrice(store.totalSimulatedRevenue),
                     valueColor: GumroadColor.pink,
                     caption: store.totalAlertsFired == 1 ? "1 alert fired" : "\(store.totalAlertsFired) alerts fired")
            StatCard(label: "TOTAL ALERTS FIRED",
                     value: "\(store.totalAlertsFired)",
                     valueColor: GumroadColor.yellow,
                     caption: "\(store.sortedProducts.count) products")
        }
    }

    // MARK: - Scheduled products pill

    private var scheduledProductsButton: some View {
        Button {
            showQueue = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GumroadColor.pink)
                Text("SCHEDULED PRODUCTS (\(store.pendingSchedules.count))")
                    .font(GumroadFont.bold(12))
                    .tracking(0.8)
                    .foregroundStyle(GumroadColor.textWhite)
                Spacer()
                if let next = store.nextPendingSchedule {
                    Text(SalesEngine.formatTrigger(Clock.date(fromMillis: next.triggerTimeMillis)))
                        .font(GumroadFont.semibold(11))
                        .foregroundStyle(GumroadColor.pink)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(GumroadColor.textSubtle)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(GumroadColor.cardElevated))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Vault

    private var vaultSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "PRODUCT VAULT",
                          trailing: "\(store.filteredProducts.count) of \(store.sortedProducts.count)")
            SearchField(text: $store.searchFilter)
            HStack(spacing: 8) {
                ForEach(FilterTab.allCases) { tab in
                    FilterChip(title: tabTitle(tab),
                               isSelected: store.activeFilterTab == tab,
                               tint: tab == .free ? GumroadColor.yellow : GumroadColor.pink) {
                        store.activeFilterTab = tab
                    }
                }
                Spacer()
                Button {
                    showSettings = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("Add")
                            .font(GumroadFont.bold(11))
                    }
                    .foregroundStyle(GumroadColor.pink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(GumroadColor.pink.opacity(0.12)))
                    .overlay(Capsule().stroke(GumroadColor.pink.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            if store.filteredProducts.isEmpty {
                EmptyStateView(icon: "shippingbox",
                               message: store.sortedProducts.isEmpty
                                   ? "Your vault is empty. Add a product from Settings & Products."
                                   : "No products match this filter.")
                    .cardStyle(radius: 16, padding: 8)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(store.filteredProducts) { product in
                        ProductCard(product: product,
                                    queuedCount: store.pendingCount(for: product.id),
                                    onClick: {
                                        Haptics.medium()
                                        store.scheduleProduct(product)
                                    },
                                    onInstantTest: {
                                        Haptics.light()
                                        store.fireInstantTest(product)
                                    },
                                    onDelete: {
                                        productPendingDelete = product
                                    })
                    }
                }
            }

            Text("Tap a product card to schedule a simulated sale burst.")
                .font(GumroadFont.medium(11))
                .foregroundStyle(GumroadColor.textSubtle)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2)
        }
    }

    private func tabTitle(_ tab: FilterTab) -> String {
        switch tab {
        case .all: return "ALL (\(store.sortedProducts.count))"
        case .paid: return "PAID (\(store.sortedProducts.filter { !$0.isFree }.count))"
        case .free: return "FREE (\(store.sortedProducts.filter { $0.isFree }.count))"
        }
    }
}
