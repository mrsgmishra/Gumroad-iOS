import Foundation
import SwiftUI

@MainActor
final class GumroadStore: ObservableObject {

    // MARK: - Published state

    @Published var products: [Product] = []
    @Published var logs: [SalesLog] = []
    @Published var schedules: [ScheduledAlert] = []

    @Published var selectedPreset: SchedulePreset = .burstDefault
    @Published var leadTimeMinutes: Int = 2
    @Published var burstCount: Int = 2
    @Published var burstDurationMinutes: Int = 30
    @Published var customHour: Int = 0
    @Published var customMinute: Int = 0
    @Published var isAutoSalesEnabled: Bool = false

    @Published var bannerMessage: String?
    @Published var searchFilter: String = ""
    @Published var activeFilterTab: FilterTab = .all
    @Published var notificationsAuthorized: Bool = false
    @Published var notificationsDenied: Bool = false

    // MARK: - Private

    private struct PersistedState: Codable {
        var products: [Product]
        var logs: [SalesLog]
        var schedules: [ScheduledAlert]
        var isAutoSalesEnabled: Bool
        var selectedPreset: SchedulePreset?
        var leadTimeMinutes: Int?
        var burstCount: Int?
        var burstDurationMinutes: Int?
        var customHour: Int?
        var customMinute: Int?
    }

    var nowProvider: () -> Date = { Date() }
    private let persistEnabled: Bool
    private let storageURL: URL
    private var nextProductIdValue: Int64 = 1
    private var nextAlertIdValue: Int64 = 1
    private var nextLogIdValue: Int64 = 1
    private var bannerTask: Task<Void, Never>?

    static let autoWindowHours = 24

    // MARK: - Init

    init(persist: Bool = true, seedProducts: [Product] = Product.seed, now: Date = Date()) {
        persistEnabled = persist
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        storageURL = base.appendingPathComponent("Gumroad", isDirectory: true).appendingPathComponent("state.json")

        let twoMinutesLater = Calendar.current.date(byAdding: .minute, value: 2, to: now) ?? now.addingTimeInterval(120)
        let comps = Calendar.current.dateComponents([.hour, .minute], from: twoMinutesLater)
        customHour = comps.hour ?? 0
        customMinute = comps.minute ?? 0

        if persist, let loaded = loadState() {
            products = loaded.products
            logs = loaded.logs
            schedules = loaded.schedules
            isAutoSalesEnabled = loaded.isAutoSalesEnabled
            if let p = loaded.selectedPreset { selectedPreset = p }
            if let v = loaded.leadTimeMinutes { leadTimeMinutes = v }
            if let v = loaded.burstCount { burstCount = v }
            if let v = loaded.burstDurationMinutes { burstDurationMinutes = v }
            if let v = loaded.customHour { customHour = v }
            if let v = loaded.customMinute { customMinute = v }
        } else {
            products = seedProducts
            logs = []
            schedules = []
        }

        nextProductIdValue = (products.map(\.id).max() ?? 0) + 1
        nextAlertIdValue = max((schedules.map(\.id).max() ?? 0) + 1, (Clock.nowMillis() & 0x3FFF_FFFF))
        nextLogIdValue = (logs.map(\.id).max() ?? 0) + 1

        reconcile(now: now)
    }

    // MARK: - Derived values

    var sortedProducts: [Product] {
        products.sorted { $0.id > $1.id }
    }

    var filteredProducts: [Product] {
        let query = searchFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return sortedProducts.filter { product in
            let matchesTab: Bool
            switch activeFilterTab {
            case .all: matchesTab = true
            case .paid: matchesTab = !product.isFree
            case .free: matchesTab = product.isFree
            }
            let matchesQuery = query.isEmpty
                || product.name.lowercased().contains(query)
                || product.category.lowercased().contains(query)
            return matchesTab && matchesQuery
        }
    }

    var pendingSchedules: [ScheduledAlert] {
        schedules.filter { $0.status == .pending }.sorted { $0.triggerTimeMillis < $1.triggerTimeMillis }
    }

    var nextPendingSchedule: ScheduledAlert? {
        pendingSchedules.first
    }

    var nextManualSchedule: ScheduledAlert? {
        pendingSchedules.first { !$0.isAutoSale }
    }

    var totalSimulatedRevenue: Double {
        logs.reduce(0) { $0 + ($1.isFree ? 0 : $1.price) }
    }

    var totalAlertsFired: Int {
        logs.count
    }

    var sortedLogs: [SalesLog] {
        logs.sorted { $0.triggeredAtMillis > $1.triggeredAtMillis }
    }

    func pendingCount(for productId: Int64) -> Int {
        schedules.filter { $0.status == .pending && $0.productId == productId }.count
    }

    func nextTrigger(for productId: Int64) -> ScheduledAlert? {
        pendingSchedules.first { $0.productId == productId }
    }

    // MARK: - Presets & settings

    func selectPreset(_ preset: SchedulePreset) {
        selectedPreset = preset
        if preset != .custom {
            leadTimeMinutes = preset.leadTimeMinutes
            burstCount = preset.burstCount
            burstDurationMinutes = preset.burstDurationMinutes
        }
        persist()
    }

    func updateBurstSettings(count: Int, durationMinutes: Int) {
        burstCount = min(max(count, 1), 20)
        burstDurationMinutes = min(max(durationMinutes, 1), 720)
        selectedPreset = .custom
        persist()
    }

    func updateLeadTime(_ minutes: Int) {
        leadTimeMinutes = min(max(minutes, 1), 1440)
        selectedPreset = .custom
        persist()
    }

    func updateCustomTime(hour: Int, minute: Int) {
        customHour = min(max(hour, 0), 23)
        customMinute = min(max(minute, 0), 59)
        selectedPreset = .custom
        persist()
    }

    var resolvedFirstStart: Date {
        let now = nowProvider()
        return Clock.date(fromMillis: SalesEngine.resolveFirstStart(preset: selectedPreset,
                                                                    leadTimeMinutes: leadTimeMinutes,
                                                                    customHour: customHour,
                                                                    customMinute: customMinute,
                                                                    now: now))
    }

    // MARK: - Products

    @discardableResult
    func addProduct(name: String, price: Double, isFree: Bool) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showBanner("Please enter a product name")
            return false
        }
        let effectivePrice = isFree ? 0 : max(0, price)
        let product = Product(id: nextProductIdValue,
                              name: trimmed,
                              price: effectivePrice,
                              isFree: isFree || effectivePrice <= 0,
                              category: isFree || effectivePrice <= 0 ? "Freebies" : "Digital Product",
                              createdAt: Clock.nowMillis())
        nextProductIdValue += 1
        products.append(product)
        showBanner("Product added to vault")
        persist()
        return true
    }

    func deleteProduct(_ product: Product) {
        products.removeAll { $0.id == product.id }
        let pendingIds = schedules.filter { $0.status == .pending && $0.productId == product.id }.map(\.id)
        schedules.removeAll { $0.productId == product.id }
        NotificationManager.shared.cancel(alertIds: pendingIds)
        showBanner("Product deleted")
        persist()
    }

    func deleteProduct(id: Int64) {
        if let product = products.first(where: { $0.id == id }) {
            deleteProduct(product)
        }
    }

    // MARK: - Scheduling

    func scheduleProduct(_ product: Product) {
        let count = max(1, burstCount)
        let duration = max(1, burstDurationMinutes)
        let now = nowProvider()
        let nowMs = Clock.millis(from: now)
        let startMs = SalesEngine.resolveFirstStart(preset: selectedPreset,
                                                   leadTimeMinutes: leadTimeMinutes,
                                                   customHour: customHour,
                                                   customMinute: customMinute,
                                                   now: now)
        let batchId = "manual_\(nowMs)_\(product.id)_\(UUID().uuidString.prefix(8))"
        let newAlerts = SalesEngine.scheduleBurst(product: product,
                                                  firstStartMillis: startMs,
                                                  count: count,
                                                  durationMinutes: duration,
                                                  isAutoSale: false,
                                                  batchId: batchId,
                                                  nowMillis: nowMs,
                                                  nextId: { self.nextAlertId() })
        schedules.append(contentsOf: newAlerts)
        newAlerts.forEach { NotificationManager.shared.schedule(alert: $0) }

        let timeString = SalesEngine.formatTrigger(Clock.date(fromMillis: startMs))
        if count > 1 {
            showBanner("⚡ Scheduled: \(product.name) (\(count) alerts in \(duration) min starting \(timeString))")
        } else {
            showBanner("⚡ Scheduled: \(product.name) (alert at \(timeString))")
        }
        persist()
    }

    func fireInstantTest(_ product: Product) {
        NotificationManager.shared.fireTest(productName: product.name, price: product.price, isFree: product.isFree)
        recordSale(productId: product.id,
                   productName: product.name,
                   price: product.price,
                   isFree: product.isFree,
                   isAutoSale: false,
                   at: Clock.millis(from: nowProvider()))
        showBanner("🔔 Instant alert triggered for \(product.name)!")
        persist()
    }

    func fireInstantTestForFirstProductOrDemo() {
        if let first = sortedProducts.first {
            fireInstantTest(first)
        } else {
            let demo = Product(id: 0,
                               name: "Demo SaaS Boilerplate",
                               price: 49.0,
                               isFree: false,
                               category: "Code",
                               createdAt: Clock.nowMillis())
            fireInstantTest(demo)
        }
    }

    func cancelSchedule(_ alert: ScheduledAlert) {
        guard let index = schedules.firstIndex(where: { $0.id == alert.id }) else { return }
        schedules[index].status = .cancelled
        schedules.remove(at: index)
        NotificationManager.shared.cancel(alertId: alert.id)
        showBanner("Cancelled scheduled alert")
        persist()
    }

    func cancelAllSchedules() {
        let pendingIds = pendingSchedules.map(\.id)
        schedules.removeAll()
        NotificationManager.shared.cancel(alertIds: pendingIds)
        showBanner("Cleared all scheduled alerts")
        persist()
    }

    func clearHistory() {
        logs.removeAll()
        showBanner("Sales history cleared")
        persist()
    }

    // MARK: - Auto sales

    func setAutoSales(_ enabled: Bool) {
        guard enabled != isAutoSalesEnabled else { return }
        isAutoSalesEnabled = enabled
        if enabled {
            ensureAutoSalesWindow(now: nowProvider())
            showBanner("Auto Sales turned ON")
        } else {
            let autoIds = schedules.filter { $0.status == .pending && $0.isAutoSale }.map(\.id)
            schedules.removeAll { $0.isAutoSale }
            NotificationManager.shared.cancel(alertIds: autoIds)
            showBanner("Auto Sales turned OFF")
        }
        persist()
    }

    func toggleAutoSales() {
        setAutoSales(!isAutoSalesEnabled)
    }

    private func ensureAutoSalesWindow(now: Date) {
        guard isAutoSalesEnabled else { return }
        let nowMs = Clock.millis(from: now)
        let endMs = nowMs + Int64(Self.autoWindowHours) * 3_600_000
        let existingBatches = Set(schedules.filter { $0.isAutoSale }.map(\.batchId))
        let newAlerts = SalesEngine.autoSalesWindow(fromMillis: nowMs,
                                                    toMillis: endMs,
                                                    products: products,
                                                    existingAutoBatches: existingBatches,
                                                    batchIdForHour: { "auto_hour_\($0 / 3_600_000)" },
                                                    nextId: { self.nextAlertId() },
                                                    nowMillis: nowMs)
        guard !newAlerts.isEmpty else { return }
        schedules.append(contentsOf: newAlerts)
        newAlerts.forEach { NotificationManager.shared.schedule(alert: $0) }
    }

    // MARK: - Reconcile

    func reconcile(now: Date? = nil) {
        let now = now ?? nowProvider()
        let nowMs = Clock.millis(from: now)
        let due = schedules
            .filter { $0.status == .pending && $0.triggerTimeMillis <= nowMs }
            .sorted { $0.triggerTimeMillis < $1.triggerTimeMillis }
        if !due.isEmpty {
            for alert in due {
                recordSale(productId: alert.productId,
                           productName: alert.productName,
                           price: alert.price,
                           isFree: alert.isFree,
                           isAutoSale: alert.isAutoSale,
                           at: max(alert.triggerTimeMillis, nowMs))
            }
            let dueIds = due.map(\.id)
            let dueSet = Set(dueIds)
            schedules.removeAll { dueSet.contains($0.id) }
            NotificationManager.shared.cancel(alertIds: dueIds)
        }
        if isAutoSalesEnabled {
            ensureAutoSalesWindow(now: now)
        }
        persist()
    }

    private func recordSale(productId: Int64,
                            productName: String,
                            price: Double,
                            isFree: Bool,
                            isAutoSale: Bool,
                            at millis: Int64) {
        if let index = products.firstIndex(where: { $0.id == productId }) {
            products[index].salesCount += 1
        }
        let log = SalesLog(id: nextLogIdValue,
                           productId: productId,
                           productName: productName,
                           price: isFree ? 0 : price,
                           isFree: isFree,
                           isAutoSale: isAutoSale,
                           triggeredAtMillis: millis)
        nextLogIdValue += 1
        logs.append(log)
        if logs.count > 500 {
            logs = Array(logs.suffix(500))
        }
    }

    // MARK: - Notifications permission

    func refreshNotificationPermission() async {
        let status = await NotificationManager.shared.authorizationStatus()
        notificationsAuthorized = (status == .authorized || status == .provisional || status == .ephemeral)
        notificationsDenied = (status == .denied)
    }

    func requestNotificationPermission() async {
        let granted = await NotificationManager.shared.requestAuthorization()
        notificationsAuthorized = granted
        await refreshNotificationPermission()
    }

    // MARK: - Banner

    func showBanner(_ message: String) {
        bannerTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            bannerMessage = message
        }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeIn(duration: 0.2)) {
                    self?.bannerMessage = nil
                }
            }
        }
    }

    func dismissBanner() {
        bannerTask?.cancel()
        withAnimation(.easeIn(duration: 0.15)) {
            bannerMessage = nil
        }
    }

    // MARK: - ID generation

    private func nextAlertId() -> Int64 {
        defer { nextAlertIdValue += 1 }
        return nextAlertIdValue
    }

    // MARK: - Persistence

    private func loadState() -> PersistedState? {
        guard let data = try? Data(contentsOf: storageURL) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode(PersistedState.self, from: data)
    }

    private func persist() {
        guard persistEnabled else { return }
        let state = PersistedState(products: products,
                                   logs: logs,
                                   schedules: schedules,
                                   isAutoSalesEnabled: isAutoSalesEnabled,
                                   selectedPreset: selectedPreset,
                                   leadTimeMinutes: leadTimeMinutes,
                                   burstCount: burstCount,
                                   burstDurationMinutes: burstDurationMinutes,
                                   customHour: customHour,
                                   customMinute: customMinute)
        do {
            try FileManager.default.createDirectory(at: storageURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(state)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            // Persistence is best-effort; the app remains fully functional in memory.
        }
    }
}
