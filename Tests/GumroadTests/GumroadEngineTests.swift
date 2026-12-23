import XCTest
@testable import Gumroad

@MainActor
final class GumroadEngineTests: XCTestCase {

    private func fixedNow() -> Date {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 6
        comps.day = 15
        comps.hour = 10
        comps.minute = 0
        comps.second = 0
        return Calendar.current.date(from: comps)!
    }

    private func makeStore(now: Date? = nil, products: [Product] = [Product.seed[0]]) -> GumroadStore {
        let date = now ?? fixedNow()
        let store = GumroadStore(persist: false, seedProducts: products, now: date)
        store.nowProvider = { date }
        return store
    }

    func testPresetMapping() {
        XCTAssertEqual(SchedulePreset.burstDefault.leadTimeMinutes, 2)
        XCTAssertEqual(SchedulePreset.burstDefault.burstCount, 2)
        XCTAssertEqual(SchedulePreset.burstDefault.burstDurationMinutes, 30)

        XCTAssertEqual(SchedulePreset.in2Min.burstCount, 1)
        XCTAssertEqual(SchedulePreset.in5Min.leadTimeMinutes, 5)
        XCTAssertEqual(SchedulePreset.in15Min.leadTimeMinutes, 15)
        XCTAssertEqual(SchedulePreset.burst3x15.leadTimeMinutes, 1)
        XCTAssertEqual(SchedulePreset.burst3x15.burstCount, 3)
        XCTAssertEqual(SchedulePreset.burst3x15.burstDurationMinutes, 15)
    }

    func testBurstTriggerTimes() {
        let start: Int64 = 1_000_000
        XCTAssertEqual(SalesEngine.burstTriggerTimes(firstStartMillis: start, count: 1, durationMinutes: 1), [start])
        XCTAssertEqual(SalesEngine.burstTriggerTimes(firstStartMillis: start, count: 2, durationMinutes: 30),
                       [start, start + 30 * 60_000])
        XCTAssertEqual(SalesEngine.burstTriggerTimes(firstStartMillis: start, count: 3, durationMinutes: 15),
                       [start, start + 7 * 60_000 + 30_000, start + 15 * 60_000])
    }

    func testCustomStartRollsToNextDayWhenInPast() {
        let now = fixedNow()
        let past = SalesEngine.customStartMillis(hour: 9, minute: 30, now: now)
        XCTAssertEqual(past - Clock.millis(from: now), 23 * 3_600_000 + 30 * 60_000)

        let future = SalesEngine.customStartMillis(hour: 12, minute: 0, now: now)
        XCTAssertEqual(future - Clock.millis(from: now), 2 * 3_600_000)
    }

    func testDefaultsMatchAndroid() {
        let store = makeStore()
        XCTAssertEqual(store.selectedPreset, .burstDefault)
        XCTAssertEqual(store.leadTimeMinutes, 2)
        XCTAssertEqual(store.burstCount, 2)
        XCTAssertEqual(store.burstDurationMinutes, 30)
        XCTAssertEqual(store.customHour, 10)
        XCTAssertEqual(store.customMinute, 2)
        XCTAssertFalse(store.isAutoSalesEnabled)
        XCTAssertEqual(store.products.count, 1)
    }

    func testSelectPresetUpdatesBurstSettings() {
        let store = makeStore()
        store.selectPreset(.burst3x15)
        XCTAssertEqual(store.leadTimeMinutes, 1)
        XCTAssertEqual(store.burstCount, 3)
        XCTAssertEqual(store.burstDurationMinutes, 15)

        store.updateBurstSettings(count: 99, durationMinutes: 5000)
        XCTAssertEqual(store.burstCount, 20)
        XCTAssertEqual(store.burstDurationMinutes, 720)
        XCTAssertEqual(store.selectedPreset, .custom)

        store.updateLeadTime(0)
        XCTAssertEqual(store.leadTimeMinutes, 1)
        store.updateLeadTime(5000)
        XCTAssertEqual(store.leadTimeMinutes, 1440)
    }

    func testScheduleProductCreatesBurstAndBanner() {
        let store = makeStore()
        let product = store.products[0]
        store.scheduleProduct(product)

        XCTAssertEqual(store.pendingSchedules.count, 2)
        XCTAssertEqual(store.pendingCount(for: product.id), 2)
        let first = store.pendingSchedules[0]
        let second = store.pendingSchedules[1]
        XCTAssertEqual(second.triggerTimeMillis - first.triggerTimeMillis, 30 * 60_000)
        XCTAssertTrue(store.bannerMessage?.hasPrefix("⚡ Scheduled: \(product.name) (2 alerts in 30 min starting ") ?? false)
    }

    func testSingleAlertBanner() {
        let store = makeStore()
        store.selectPreset(.in5Min)
        let product = store.products[0]
        store.scheduleProduct(product)
        XCTAssertEqual(store.pendingSchedules.count, 1)
        XCTAssertTrue(store.bannerMessage?.hasPrefix("⚡ Scheduled: \(product.name) (alert at ") ?? false)
        XCTAssertEqual(store.pendingSchedules[0].triggerTimeMillis - Clock.millis(from: fixedNow()), 5 * 60_000)
    }

    func testReconcileFiresDueAlertsIntoHistory() {
        let now = fixedNow()
        let store = makeStore(now: now)
        let product = store.products[0]
        store.scheduleProduct(product)
        XCTAssertEqual(store.pendingSchedules.count, 2)

        let afterFirst = now.addingTimeInterval(3 * 60)
        store.reconcile(now: afterFirst)
        XCTAssertEqual(store.pendingSchedules.count, 1)
        XCTAssertEqual(store.logs.count, 1)
        XCTAssertEqual(store.products[0].salesCount, 1)
        XCTAssertEqual(store.totalSimulatedRevenue, 39.0, accuracy: 0.001)

        let afterSecond = now.addingTimeInterval(40 * 60)
        store.reconcile(now: afterSecond)
        XCTAssertEqual(store.pendingSchedules.count, 0)
        XCTAssertEqual(store.logs.count, 2)
        XCTAssertEqual(store.products[0].salesCount, 2)
        XCTAssertEqual(store.totalAlertsFired, 2)
    }

    func testFireInstantTestLogsSaleAndBanner() {
        let store = makeStore()
        let product = store.products[0]
        store.fireInstantTest(product)
        XCTAssertEqual(store.logs.count, 1)
        XCTAssertEqual(store.products[0].salesCount, 1)
        XCTAssertEqual(store.bannerMessage, "🔔 Instant alert triggered for \(product.name)!")
    }

    func testFireInstantTestWithEmptyVaultUsesDemoProduct() {
        let store = makeStore(products: [])
        store.fireInstantTestForFirstProductOrDemo()
        XCTAssertEqual(store.logs.count, 1)
        XCTAssertEqual(store.logs[0].productName, "Demo SaaS Boilerplate")
        XCTAssertEqual(store.logs[0].price, 49.0, accuracy: 0.001)
    }

    func testAddProductFreeAndPaid() {
        let store = makeStore()
        XCTAssertFalse(store.addProduct(name: "   ", price: 10, isFree: false))
        XCTAssertTrue(store.addProduct(name: "  My Kit  ", price: 12.5, isFree: false))
        XCTAssertTrue(store.addProduct(name: "Freebie", price: 99, isFree: true))

        let free = store.products.first { $0.name == "Freebie" }!
        XCTAssertTrue(free.isFree)
        XCTAssertEqual(free.price, 0)
        XCTAssertEqual(free.category, "Freebies")

        let paid = store.products.first { $0.name == "My Kit" }!
        XCTAssertFalse(paid.isFree)
        XCTAssertEqual(paid.price, 12.5, accuracy: 0.001)
        XCTAssertEqual(paid.category, "Digital Product")
    }

    func testCancelAndDeleteAndClear() {
        let store = makeStore()
        let product = store.products[0]
        store.scheduleProduct(product)
        let first = store.pendingSchedules[0]
        store.cancelSchedule(first)
        XCTAssertEqual(store.pendingSchedules.count, 1)
        XCTAssertEqual(store.bannerMessage, "Cancelled scheduled alert")

        store.cancelAllSchedules()
        XCTAssertEqual(store.pendingSchedules.count, 0)
        XCTAssertEqual(store.bannerMessage, "Cleared all scheduled alerts")

        store.fireInstantTest(product)
        XCTAssertEqual(store.logs.count, 1)
        store.clearHistory()
        XCTAssertEqual(store.logs.count, 0)
        XCTAssertEqual(store.bannerMessage, "Sales history cleared")

        store.scheduleProduct(product)
        store.deleteProduct(product)
        XCTAssertTrue(store.products.isEmpty)
        XCTAssertEqual(store.pendingSchedules.count, 0)
    }

    func testAutoSalesGeneratesThreePerHour() {
        let store = makeStore()
        store.setAutoSales(true)
        XCTAssertTrue(store.isAutoSalesEnabled)
        let auto = store.pendingSchedules.filter { $0.isAutoSale }
        XCTAssertGreaterThanOrEqual(auto.count, 69)

        let grouped = Dictionary(grouping: auto, by: { $0.batchId })
        XCTAssertGreaterThanOrEqual(grouped.count, 23)
        var fullBatches = 0
        for (_, alerts) in grouped {
            XCTAssertLessThanOrEqual(alerts.count, 3)
            guard alerts.count == 3 else { continue }
            fullBatches += 1
            let minutes = alerts
                .map { Int(($0.triggerTimeMillis % 3_600_000) / 60_000) }
                .sorted()
            XCTAssertTrue(minutes[0] <= 17)
            XCTAssertTrue(minutes[1] >= 20 && minutes[1] <= 37)
            XCTAssertTrue(minutes[2] >= 40 && minutes[2] <= 57)
        }
        XCTAssertGreaterThanOrEqual(fullBatches, 23)

        store.setAutoSales(false)
        XCTAssertTrue(store.pendingSchedules.filter { $0.isAutoSale }.isEmpty)
        XCTAssertEqual(store.bannerMessage, "Auto Sales turned OFF")
    }

    func testFilteringAndSearch() {
        let store = makeStore(products: Product.seed)
        XCTAssertEqual(store.filteredProducts.count, 6)
        store.activeFilterTab = .free
        XCTAssertEqual(store.filteredProducts.count, 2)
        store.activeFilterTab = .paid
        XCTAssertEqual(store.filteredProducts.count, 4)
        store.activeFilterTab = .all
        store.searchFilter = "figma"
        XCTAssertEqual(store.filteredProducts.count, 1)
        XCTAssertEqual(store.filteredProducts[0].name, "Figma Design System UI Kit Pro")
    }
}
