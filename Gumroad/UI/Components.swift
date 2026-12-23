import SwiftUI

// MARK: - Stat card

struct StatCard: View {
    let label: String
    let value: String
    let valueColor: Color
    var caption: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(GumroadFont.semibold(10))
                .tracking(1.2)
                .foregroundStyle(GumroadColor.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(GumroadFont.bold(24))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let caption {
                Text(caption)
                    .font(GumroadFont.medium(10))
                    .foregroundStyle(GumroadColor.textSubtle)
            }
        }
        .cardStyle(radius: 16, padding: 14)
    }
}

// MARK: - Filter chip

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    var tint: Color = GumroadColor.pink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(GumroadFont.semibold(12))
                .foregroundStyle(isSelected ? GumroadColor.textDark : GumroadColor.textMuted)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(isSelected ? tint : GumroadColor.cardElevated)
                )
                .overlay(
                    Capsule().stroke(isSelected ? Color.clear : GumroadColor.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pill button

struct PillButtonStyle: ButtonStyle {
    var background: Color = GumroadColor.pink
    var foreground: Color = GumroadColor.textDark
    var border: Color = Color.clear

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(GumroadFont.bold(13))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(background.opacity(configuration.isPressed ? 0.8 : 1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
    }
}

struct OutlinePillButtonStyle: ButtonStyle {
    var tint: Color = GumroadColor.textWhite
    var border: Color = GumroadColor.borderLight

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(GumroadFont.semibold(13))
            .foregroundStyle(tint)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(GumroadColor.cardElevated.opacity(configuration.isPressed ? 0.6 : 1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
    }
}

// MARK: - Banner

struct BannerView: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(message)
                .font(GumroadFont.semibold(12))
                .foregroundStyle(GumroadColor.textWhite)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(GumroadColor.textMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(GumroadColor.cardElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(GumroadColor.pink.opacity(0.6), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        .padding(.horizontal, 16)
    }
}

// MARK: - Search field

struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GumroadColor.textSubtle)
            TextField("", text: $text, prompt: Text("Search products...").foregroundStyle(GumroadColor.textSubtle))
                .font(GumroadFont.regular(14))
                .foregroundStyle(GumroadColor.textWhite)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(GumroadColor.textSubtle)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(GumroadColor.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(GumroadColor.border, lineWidth: 1)
        )
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(GumroadFont.bold(11))
                .tracking(1.4)
                .foregroundStyle(GumroadColor.textMuted)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(GumroadFont.semibold(11))
                    .foregroundStyle(GumroadColor.textSubtle)
            }
        }
    }
}

// MARK: - Product card

struct ProductCard: View {
    let product: Product
    let queuedCount: Int
    let onClick: () -> Void
    let onInstantTest: () -> Void
    let onDelete: () -> Void

    @State private var pressed = false

    private var cardBorder: Color {
        pressed ? GumroadColor.pink.opacity(0.7) : GumroadColor.border
    }

    private var cardFill: Color {
        pressed ? Color(hex: 0x111116) : GumroadColor.cardElevated
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(product.name)
                    .font(GumroadFont.bold(16))
                    .foregroundStyle(GumroadColor.textWhite)
                    .lineLimit(1)
                    .truncationMode(.tail)
                HStack(spacing: 8) {
                    if product.isFree {
                        Text("FREE DOWNLOAD")
                            .font(GumroadFont.bold(10))
                            .tracking(0.6)
                            .foregroundStyle(GumroadColor.pink)
                    } else {
                        Text("$" + SalesEngine.formatPrice(product.price))
                            .font(GumroadFont.bold(15))
                            .foregroundStyle(GumroadColor.pink)
                    }
                    if queuedCount > 0 {
                        Text("\(queuedCount) queued")
                            .font(GumroadFont.bold(10))
                            .foregroundStyle(GumroadColor.pink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(GumroadColor.pink.opacity(0.14)))
                            .overlay(Capsule().stroke(GumroadColor.pink.opacity(0.5), lineWidth: 1))
                    }
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                Button(action: onInstantTest) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(GumroadColor.yellow)
                        .frame(width: 34, height: 34)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(GumroadColor.cardElevated))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Test Fire Alert")

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(GumroadColor.textMuted)
                        .frame(width: 34, height: 34)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(GumroadColor.cardElevated))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(GumroadColor.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete Product")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(cardBorder, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture { onClick() }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        withAnimation(.easeOut(duration: 0.12)) { pressed = true }
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeOut(duration: 0.15)) { pressed = false }
                }
        )
    }
}

// MARK: - Time select controller

struct TimeSelectController: View {
    @ObservedObject var store: GumroadStore
    let onOpenTimePicker: () -> Void

    @State private var showBurstConfig = false

    private var nextTriggerText: String {
        if store.selectedPreset == .custom {
            let time = SalesEngine.formatTrigger(store.resolvedFirstStart)
            return "Next trigger: at \(time) (Tap to edit)"
        }
        return "Next trigger: \(max(1, store.leadTimeMinutes))m from now"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("MANUAL SCHEDULE")
                    .font(GumroadFont.bold(10))
                    .tracking(1.4)
                    .foregroundStyle(GumroadColor.textMuted)
                Spacer()
                Button(action: onOpenTimePicker) {
                    HStack(spacing: 5) {
                        Image(systemName: "clock")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Edit Schedule Time")
                            .font(GumroadFont.semibold(11))
                    }
                    .foregroundStyle(GumroadColor.pink)
                }
                .buttonStyle(.plain)
            }

            Button(action: onOpenTimePicker) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(nextTriggerText)
                        .font(GumroadFont.bold(19))
                        .foregroundStyle(GumroadColor.textWhite)
                        .multilineTextAlignment(.leading)
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(GumroadColor.textSubtle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SchedulePreset.allCases) { preset in
                        FilterChip(title: preset.label, isSelected: store.selectedPreset == preset) {
                            Haptics.light()
                            store.selectPreset(preset)
                        }
                    }
                }
                .padding(.vertical, 1)
            }

            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showBurstConfig.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .bold))
                        Text("BURST CONFIG")
                            .font(GumroadFont.bold(11))
                            .tracking(0.8)
                    }
                    .foregroundStyle(showBurstConfig ? GumroadColor.textDark : GumroadColor.pink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        Capsule().fill(showBurstConfig ? GumroadColor.pink : GumroadColor.cardElevated)
                    )
                    .overlay(Capsule().stroke(GumroadColor.border, lineWidth: showBurstConfig ? 0 : 1))
                }
                .buttonStyle(.plain)

                Text("\(store.burstCount) alerts / \(store.burstDurationMinutes)m")
                    .font(GumroadFont.medium(12))
                    .foregroundStyle(GumroadColor.textMuted)
                Spacer()
                Toggle("", isOn: Binding(get: { store.isAutoSalesEnabled },
                                         set: { newValue in
                                             Haptics.light()
                                             store.setAutoSales(newValue)
                                         }))
                    .labelsHidden()
                    .tint(GumroadColor.pink)
                    .scaleEffect(0.82)
                    .frame(width: 44, height: 26)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("AUTO-SALES")
                    .font(GumroadFont.bold(10))
                    .tracking(1.2)
                    .foregroundStyle(GumroadColor.textMuted)
                Text(store.isAutoSalesEnabled
                     ? "Auto Sales ON: 3 randomized sales/hour enabled"
                     : "Auto Sales OFF: 3 randomized sales/hour when enabled")
                    .font(GumroadFont.medium(12))
                    .foregroundStyle(store.isAutoSalesEnabled ? GumroadColor.green : GumroadColor.textSubtle)
            }

            if showBurstConfig {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("CUSTOMIZE BURST & TIMING")
                            .font(GumroadFont.bold(10))
                            .tracking(1.2)
                            .foregroundStyle(GumroadColor.pink)
                        Spacer()
                        Button("Done") {
                            withAnimation(.easeInOut(duration: 0.2)) { showBurstConfig = false }
                        }
                        .font(GumroadFont.bold(12))
                        .foregroundStyle(GumroadColor.textWhite)
                        .buttonStyle(.plain)
                    }

                    StepperRow(title: "Alerts Count:",
                               valueText: "\(store.burstCount)",
                               onDecrement: { store.updateBurstSettings(count: store.burstCount - 1, durationMinutes: store.burstDurationMinutes) },
                               onIncrement: { store.updateBurstSettings(count: store.burstCount + 1, durationMinutes: store.burstDurationMinutes) })

                    StepperRow(title: "Time Window:",
                               valueText: "\(store.burstDurationMinutes) m",
                               onDecrement: { store.updateBurstSettings(count: store.burstCount, durationMinutes: store.burstDurationMinutes - 1) },
                               onIncrement: { store.updateBurstSettings(count: store.burstCount, durationMinutes: store.burstDurationMinutes + 1) })

                    StepperRow(title: "Default Start Lead Time:",
                               valueText: "+\(store.leadTimeMinutes) min",
                               onDecrement: { store.updateLeadTime(store.leadTimeMinutes - 1) },
                               onIncrement: { store.updateLeadTime(store.leadTimeMinutes + 1) })
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(GumroadColor.dark)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(GumroadColor.border, lineWidth: 1)
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .cardStyle(radius: 18, padding: 16)
    }
}

struct StepperRow: View {
    let title: String
    let valueText: String
    let onDecrement: () -> Void
    let onIncrement: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(GumroadFont.semibold(12))
                .foregroundStyle(GumroadColor.textMuted)
            Spacer(minLength: 4)
            Button(action: { Haptics.light(); onDecrement() }) {
                Image(systemName: "minus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(GumroadColor.textWhite)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(GumroadColor.cardElevated))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(GumroadColor.borderLight, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Text(valueText)
                .font(GumroadFont.bold(13))
                .foregroundStyle(GumroadColor.textWhite)
                .frame(minWidth: 58)
                .multilineTextAlignment(.center)
            Button(action: { Haptics.light(); onIncrement() }) {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(GumroadColor.textDark)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(GumroadColor.pink))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Sheet chrome

struct SheetHeader: View {
    let title: String
    let onClose: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(GumroadFont.bold(16))
                .tracking(0.8)
                .foregroundStyle(GumroadColor.textWhite)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(GumroadColor.textMuted)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(GumroadColor.cardElevated))
                    .overlay(Circle().stroke(GumroadColor.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
}

struct EmptyStateView: View {
    let icon: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(GumroadColor.textDim)
            Text(message)
                .font(GumroadFont.medium(13))
                .foregroundStyle(GumroadColor.textSubtle)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}
