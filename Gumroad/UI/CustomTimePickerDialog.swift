import SwiftUI

struct CustomTimePickerDialog: View {
    @EnvironmentObject private var store: GumroadStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTime: Date = Date()

    var body: some View {
        ZStack {
            GumroadColor.black.ignoresSafeArea()
            VStack(spacing: 0) {
                SheetHeader(title: "Set Trigger Time") { dismiss() }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Edit Schedule Time")
                            .font(GumroadFont.bold(13))
                            .foregroundStyle(GumroadColor.textWhite)

                        DatePicker("", selection: $selectedTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .datePickerStyle(.wheel)
                            .frame(maxWidth: .infinity)
                            .colorScheme(.dark)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Time Window:")
                                    .font(GumroadFont.semibold(12))
                                    .foregroundStyle(GumroadColor.textMuted)
                                Spacer()
                                Text("\(store.burstDurationMinutes) min")
                                    .font(GumroadFont.bold(12))
                                    .foregroundStyle(GumroadColor.textWhite)
                            }
                            HStack {
                                Text("Alerts Count:")
                                    .font(GumroadFont.semibold(12))
                                    .foregroundStyle(GumroadColor.textMuted)
                                Spacer()
                                Text("\(store.burstCount)")
                                    .font(GumroadFont.bold(12))
                                    .foregroundStyle(GumroadColor.textWhite)
                            }
                            Text("Next trigger: at \(SalesEngine.formatTrigger(selectedTime)) (Tap to edit)")
                                .font(GumroadFont.medium(11))
                                .foregroundStyle(GumroadColor.pink)
                                .padding(.top, 2)
                        }
                        .cardStyle(radius: 14, padding: 14, fill: GumroadColor.dark)

                        HStack(spacing: 10) {
                            Button("Cancel") { dismiss() }
                                .buttonStyle(OutlinePillButtonStyle(tint: GumroadColor.textMuted))
                            Button("Save Time") {
                                let comps = Calendar.current.dateComponents([.hour, .minute], from: selectedTime)
                                Haptics.success()
                                store.updateCustomTime(hour: comps.hour ?? 0, minute: comps.minute ?? 0)
                                dismiss()
                            }
                            .buttonStyle(PillButtonStyle(background: GumroadColor.pink, foreground: GumroadColor.textDark))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            selectedTime = store.resolvedFirstStart
        }
    }
}
