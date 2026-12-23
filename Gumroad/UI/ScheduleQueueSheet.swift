import SwiftUI

struct ScheduleQueueSheet: View {
    @EnvironmentObject private var store: GumroadStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            GumroadColor.black.ignoresSafeArea()
            VStack(spacing: 0) {
                SheetHeader(title: "SCHEDULED PRODUCTS (\(store.pendingSchedules.count))") { dismiss() }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Next trigger: alerts fire automatically in the background and are added to your sales log.")
                            .font(GumroadFont.medium(12))
                            .foregroundStyle(GumroadColor.textSubtle)
                            .fixedSize(horizontal: false, vertical: true)

                        if store.pendingSchedules.isEmpty {
                            EmptyStateView(icon: "bell.slash", message: "No pending schedules")
                                .cardStyle(radius: 16, padding: 8)
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(store.pendingSchedules) { alert in
                                    queueRow(alert)
                                }
                            }
                        }

                        if !store.pendingSchedules.isEmpty {
                            Button {
                                Haptics.light()
                                store.cancelAllSchedules()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "xmark.circle")
                                    Text("Cancel All")
                                }
                            }
                            .buttonStyle(OutlinePillButtonStyle(tint: GumroadColor.pink, border: GumroadColor.pink.opacity(0.4)))
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func queueRow(_ alert: ScheduledAlert) -> some View {
        let date = Clock.date(fromMillis: alert.triggerTimeMillis)
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(alert.productName)
                        .font(GumroadFont.bold(14))
                        .foregroundStyle(GumroadColor.textWhite)
                        .lineLimit(1)
                    if alert.isAutoSale {
                        Text("AUTO")
                            .font(GumroadFont.bold(8))
                            .tracking(0.6)
                            .foregroundStyle(GumroadColor.textDark)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(GumroadColor.yellow))
                    }
                }
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(GumroadColor.pink)
                    Text("Next trigger: \(SalesEngine.formatTriggerFull(date))")
                        .font(GumroadFont.medium(11))
                        .foregroundStyle(GumroadColor.textMuted)
                }
                Text(alert.displayAmount)
                    .font(GumroadFont.semibold(12))
                    .foregroundStyle(alert.isFree ? GumroadColor.yellow : GumroadColor.pink)
            }
            Spacer(minLength: 0)
            Button("Cancel Alert") {
                Haptics.light()
                store.cancelSchedule(alert)
            }
            .font(GumroadFont.semibold(11))
            .foregroundStyle(GumroadColor.textWhite)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(GumroadColor.cardElevated))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(GumroadColor.borderLight, lineWidth: 1))
            .buttonStyle(.plain)
        }
        .cardStyle(radius: 16, padding: 14)
    }
}
