import SwiftUI

struct SalesHistorySheet: View {
    @EnvironmentObject private var store: GumroadStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            GumroadColor.black.ignoresSafeArea()
            VStack(spacing: 0) {
                SheetHeader(title: "SALES ACTIVITY LOG") { dismiss() }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            StatCard(label: "TOTAL SIMULATED",
                                     value: "$" + SalesEngine.formatPrice(store.totalSimulatedRevenue),
                                     valueColor: GumroadColor.pink)
                            StatCard(label: "ALERTS FIRED",
                                     value: "\(store.totalAlertsFired)",
                                     valueColor: GumroadColor.yellow)
                        }

                        HStack {
                            Text("Sales History")
                                .font(GumroadFont.bold(13))
                                .foregroundStyle(GumroadColor.textWhite)
                            Spacer()
                            if !store.logs.isEmpty {
                                Button("Clear History") {
                                    Haptics.light()
                                    store.clearHistory()
                                }
                                .font(GumroadFont.semibold(11))
                                .foregroundStyle(GumroadColor.yellow)
                                .buttonStyle(.plain)
                            }
                        }

                        if store.sortedLogs.isEmpty {
                            EmptyStateView(icon: "tray", message: "No sales logged yet")
                                .cardStyle(radius: 16, padding: 8)
                        } else {
                            LazyVStack(spacing: 8) {
                                ForEach(store.sortedLogs) { log in
                                    historyRow(log)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func historyRow(_ log: SalesLog) -> some View {
        let now = Date()
        let triggerDate = Clock.date(fromMillis: log.triggeredAtMillis)
        return HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill((log.isAutoSale ? GumroadColor.yellow : GumroadColor.pink).opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: log.isAutoSale ? "bolt.fill" : (log.isFree ? "arrow.down.circle.fill" : "dollarsign"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(log.isAutoSale ? GumroadColor.yellow : GumroadColor.pink)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(log.productName)
                    .font(GumroadFont.bold(13))
                    .foregroundStyle(GumroadColor.textWhite)
                    .lineLimit(1)
                Text(SalesEngine.formatHistoryDate(triggerDate))
                    .font(GumroadFont.medium(10))
                    .foregroundStyle(GumroadColor.textSubtle)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                Text(log.displayAmount)
                    .font(GumroadFont.bold(12))
                    .foregroundStyle(log.isFree ? GumroadColor.yellow : GumroadColor.pink)
                Text(SalesEngine.relativeTime(fromMillis: log.triggeredAtMillis, now: now))
                    .font(GumroadFont.medium(10))
                    .foregroundStyle(GumroadColor.textSubtle)
            }
        }
        .cardStyle(radius: 14, padding: 12)
    }
}
