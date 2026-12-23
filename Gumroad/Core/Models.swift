import Foundation

enum SchedulePreset: String, CaseIterable, Codable, Identifiable {
    case burstDefault = "BURST_DEFAULT"
    case in2Min = "IN_2_MIN"
    case in5Min = "IN_5_MIN"
    case in15Min = "IN_15_MIN"
    case burst3x15 = "BURST_3_15M"
    case custom = "CUSTOM"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .burstDefault: return "2 in 30m"
        case .in2Min: return "+2 Min"
        case .in5Min: return "+5 Min"
        case .in15Min: return "+15 Min"
        case .burst3x15: return "3 in 15m"
        case .custom: return "Custom Time"
        }
    }

    var detail: String {
        switch self {
        case .burstDefault: return "2 alerts across 30 minutes"
        case .in2Min: return "1 alert after 2 minutes"
        case .in5Min: return "1 alert after 5 minutes"
        case .in15Min: return "1 alert after 15 minutes"
        case .burst3x15: return "3 alerts across 15 minutes"
        case .custom: return "Pick your own trigger time"
        }
    }

    var leadTimeMinutes: Int {
        switch self {
        case .burstDefault: return 2
        case .in2Min: return 2
        case .in5Min: return 5
        case .in15Min: return 15
        case .burst3x15: return 1
        case .custom: return 2
        }
    }

    var burstCount: Int {
        switch self {
        case .burstDefault: return 2
        case .in2Min, .in5Min, .in15Min: return 1
        case .burst3x15: return 3
        case .custom: return 2
        }
    }

    var burstDurationMinutes: Int {
        switch self {
        case .burstDefault: return 30
        case .in2Min, .in5Min, .in15Min: return 1
        case .burst3x15: return 15
        case .custom: return 30
        }
    }
}

enum AlertStatus: String, Codable {
    case pending = "PENDING"
    case fired = "FIRED"
    case cancelled = "CANCELLED"
}

struct Product: Identifiable, Codable, Equatable {
    var id: Int64
    var name: String
    var price: Double
    var isFree: Bool
    var currency: String = "$"
    var category: String = "Digital Product"
    var salesCount: Int = 0
    var createdAt: Int64

    var displayPrice: String {
        if isFree || price <= 0 { return "FREE DOWNLOAD" }
        return "$" + String(format: "%.2f", price)
    }

    static let seed: [Product] = [
        Product(id: 1, name: "Notion Ultimate Freelancer OS", price: 39.00, isFree: false, category: "Templates", createdAt: 1_700_000_000_000),
        Product(id: 2, name: "300+ ChatGPT Creator Prompts", price: 0, isFree: true, category: "Freebies", createdAt: 1_700_000_001_000),
        Product(id: 3, name: "Figma Design System UI Kit Pro", price: 69.00, isFree: false, category: "Design", createdAt: 1_700_000_002_000),
        Product(id: 4, name: "Solopreneur SaaS Kotlin Boilerplate", price: 99.00, isFree: false, category: "Code", createdAt: 1_700_000_003_000),
        Product(id: 5, name: "Minimalist Icon Pack (1500+ Icons)", price: 0, isFree: true, category: "Freebies", createdAt: 1_700_000_004_000),
        Product(id: 6, name: "Zero to $10k/mo Ebook Guide", price: 19.99, isFree: false, category: "Books", createdAt: 1_700_000_005_000)
    ]
}

struct SalesLog: Identifiable, Codable, Equatable {
    var id: Int64
    var productId: Int64
    var productName: String
    var price: Double
    var isFree: Bool
    var isAutoSale: Bool
    var triggeredAtMillis: Int64

    var displayAmount: String {
        if isFree || price <= 0 { return "Free download" }
        return "$" + String(format: "%.2f", price)
    }
}

struct ScheduledAlert: Identifiable, Codable, Equatable {
    var id: Int64
    var productId: Int64
    var productName: String
    var price: Double
    var isFree: Bool
    var triggerTimeMillis: Int64
    var isAutoSale: Bool
    var batchId: String
    var status: AlertStatus = .pending
    var createdAt: Int64

    var displayAmount: String {
        if isFree || price <= 0 { return "Free download" }
        return "$" + String(format: "%.2f", price)
    }
}

enum FilterTab: String, CaseIterable, Identifiable {
    case all = "ALL"
    case paid = "PAID"
    case free = "FREE"

    var id: String { rawValue }
}

enum Clock {
    static func nowMillis() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000)
    }

    static func date(fromMillis ms: Int64) -> Date {
        Date(timeIntervalSince1970: Double(ms) / 1000.0)
    }

    static func millis(from date: Date) -> Int64 {
        Int64(date.timeIntervalSince1970 * 1000)
    }
}
