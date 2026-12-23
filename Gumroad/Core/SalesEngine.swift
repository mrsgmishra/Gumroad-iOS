import Foundation

enum SalesEngine {

    // MARK: - Burst scheduling

    static func burstTriggerTimes(firstStartMillis: Int64, count: Int, durationMinutes: Int) -> [Int64] {
        let clampedCount = max(1, count)
        guard clampedCount > 1 else { return [firstStartMillis] }
        let windowMillis = Int64(max(1, durationMinutes)) * 60_000
        let step = windowMillis / Int64(clampedCount - 1)
        return (0..<clampedCount).map { firstStartMillis + Int64($0) * step }
    }

    static func customStartMillis(hour: Int, minute: Int, now: Date, calendar: Calendar = .current) -> Int64 {
        var comps = calendar.dateComponents([.year, .month, .day], from: now)
        comps.hour = min(max(hour, 0), 23)
        comps.minute = min(max(minute, 0), 59)
        comps.second = 0
        comps.nanosecond = 0
        var date = calendar.date(from: comps) ?? now
        if date.timeIntervalSince1970 * 1000 <= now.timeIntervalSince1970 * 1000 {
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date.addingTimeInterval(86_400)
        }
        return Clock.millis(from: date)
    }

    static func resolveFirstStart(preset: SchedulePreset,
                                  leadTimeMinutes: Int,
                                  customHour: Int,
                                  customMinute: Int,
                                  now: Date) -> Int64 {
        if preset == .custom && customHour >= 0 && customMinute >= 0 {
            return customStartMillis(hour: customHour, minute: customMinute, now: now)
        }
        let lead = max(1, leadTimeMinutes)
        return Clock.millis(from: now) + Int64(lead) * 60_000
    }

    static func scheduleBurst(product: Product,
                              firstStartMillis: Int64,
                              count: Int,
                              durationMinutes: Int,
                              isAutoSale: Bool = false,
                              batchId: String? = nil,
                              nowMillis: Int64,
                              nextId: () -> Int64) -> [ScheduledAlert] {
        let clampedCount = min(max(count, 1), 50)
        let clampedDuration = min(max(durationMinutes, 1), 1440)
        let batch = batchId ?? "burst_\(firstStartMillis)_\(clampedCount)"
        return burstTriggerTimes(firstStartMillis: firstStartMillis, count: clampedCount, durationMinutes: clampedDuration)
            .map { trigger in
                ScheduledAlert(id: nextId(),
                               productId: product.id,
                               productName: product.name,
                               price: product.price,
                               isFree: product.isFree,
                               triggerTimeMillis: trigger,
                               isAutoSale: isAutoSale,
                               batchId: batch,
                               status: .pending,
                               createdAt: nowMillis)
            }
    }

    // MARK: - Auto sales

    static let autoSalesPerHour = 3

    /// Generates 3 randomized sales for an hour slot. Minutes fall into the 20-minute
    /// buckets [0..17], [20..37] and [40..57] with up to 30s of jitter.
    static func autoSaleTriggers(hourStartMillis: Int64, random: inout SeededRandom) -> [Int64] {
        let buckets = [(0, 17), (20, 37), (40, 57)]
        return buckets.map { range in
            let minute = Int.random(in: range.0...range.1, using: &random)
            let jitterMillis = Int.random(in: 0...30_000, using: &random)
            return hourStartMillis + Int64(minute) * 60_000 + Int64(jitterMillis)
        }
    }

    struct SeededRandom: RandomNumberGenerator {
        private var state: UInt64
        init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }

    /// Materializes the simulated auto-sales for every hour slot in `[fromMillis, toMillis)`.
    static func autoSalesWindow(fromMillis: Int64,
                                toMillis: Int64,
                                products: [Product],
                                existingAutoBatches: Set<String>,
                                batchIdForHour: (Int64) -> String,
                                nextId: () -> Int64,
                                nowMillis: Int64) -> [ScheduledAlert] {
        guard !products.isEmpty, toMillis > fromMillis else { return [] }
        var alerts: [ScheduledAlert] = []
        let hourMillis: Int64 = 3_600_000
        var hourStart = fromMillis - (fromMillis % hourMillis)
        while hourStart < toMillis {
            let batch = batchIdForHour(hourStart)
            if !existingAutoBatches.contains(batch) {
                var rng = SeededRandom(seed: UInt64(bitPattern: Int64(hourStart)) ^ 0xA5A5_5A5A_1234_5678)
                let triggers = autoSaleTriggers(hourStartMillis: hourStart, random: &rng)
                for trigger in triggers where trigger > nowMillis && trigger < toMillis {
                    let product = products[Int.random(in: 0..<products.count, using: &rng)]
                    alerts.append(ScheduledAlert(id: nextId(),
                                                 productId: product.id,
                                                 productName: product.name,
                                                 price: product.price,
                                                 isFree: product.isFree,
                                                 triggerTimeMillis: trigger,
                                                 isAutoSale: true,
                                                 batchId: batch,
                                                 status: .pending,
                                                 createdAt: nowMillis))
                }
            }
            hourStart += hourMillis
        }
        return alerts
    }

    // MARK: - Formatting helpers

    static func formatPrice(_ price: Double) -> String {
        String(format: "%.2f", price)
    }

    static func formatTrigger(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    static func formatTriggerFull(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, h:mm a"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    static func formatHistoryDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, h:mm:ss a"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    static func relativeTime(fromMillis ms: Int64, now: Date) -> String {
        let delta = max(0, Int(now.timeIntervalSince1970) - Int(ms / 1000))
        if delta < 60 { return "just now" }
        if delta < 3600 { return "\(delta / 60)m ago" }
        if delta < 86_400 { return "\(delta / 3600)h ago" }
        return "\(delta / 86_400)d ago"
    }

    static func scheduleNotification(productName: String, price: Double, isFree: Bool) -> (title: String, body: String) {
        if isFree || price <= 0 {
            return ("New download!", "\(productName) was just downloaded for free.")
        }
        return ("New sale!", "\(productName) just sold for $\(formatPrice(price))")
    }
}
