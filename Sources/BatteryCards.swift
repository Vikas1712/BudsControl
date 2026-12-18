import SwiftUI

/// Three cards for the left bud, right bud and case: ring, big percentage, and what it's doing.
struct BatteryCards: View {
    @ObservedObject var buds: BudsController

    var body: some View {
        HStack(spacing: 8) {
            BatteryCard(name: "Left", symbol: "L", battery: buds.left, status: status(1, buds.left), last: buds.lastKnown[1])
            BatteryCard(name: "Right", symbol: "R", battery: buds.right, status: status(2, buds.right), last: buds.lastKnown[2])
            BatteryCard(name: "Case", symbol: "airpods.chargingcase", battery: buds.caseBattery,
                        status: buds.caseBattery?.charging == true ? "Charging" : buds.caseBattery == nil ? "Closed" : "Case",
                        last: buds.lastKnown[3])
        }
    }

    private func status(_ side: Int, _ battery: BudsController.Battery?) -> String {
        if battery?.charging == true { return "Charging" }
        switch buds.wear[side] {
        case .inEar: return "In ear"
        case .outOfEar: return "Out"
        case .inCase: return "In case"
        case nil: return battery == nil ? "—" : " "
        }
    }
}

private struct BatteryCard: View {
    let name: String
    let symbol: String
    let battery: BudsController.Battery?
    let status: String
    /// Shown greyed, with its age, while there's no live reading.
    var last: BudsController.LastReading?

    private var stale: BudsController.LastReading? { battery == nil ? last : nil }

    var body: some View {
        VStack(spacing: 4) {
            BatteryRing(level: battery?.level ?? stale?.level, charging: battery?.charging == true, size: 30, lineWidth: 2.5,
                        symbol: symbol, letter: symbol.count == 1 ? symbol : nil)
            HStack(spacing: 1) {
                if battery?.charging == true {
                    Image(systemName: "bolt.fill").font(.system(size: 9)).foregroundStyle(.green)
                }
                Text((battery?.level ?? stale?.level).map { "\($0)%" } ?? "—")
                    .font(.system(.title3, design: .rounded).monospacedDigit().weight(.semibold))
                    .foregroundStyle(stale != nil ? Color.secondary : low ? Color.red : Color.primary)
                    .contentTransition(.numericText())
            }
            Text(stale.map { Self.age($0.date) } ?? status)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .roundedRectGlass(cornerRadius: 14)
        .animation(.snappy, value: battery?.level)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    /// "2 h ago", "5 min ago", "just now".
    private static func age(_ date: Date) -> String {
        let minutes = Int(Date().timeIntervalSince(date) / 60)
        if minutes < 1 { return "just now" }
        if minutes < 60 { return "\(minutes) min ago" }
        if minutes < 48 * 60 { return "\(minutes / 60) h ago" }
        return "\(minutes / (24 * 60)) d ago"
    }

    private var low: Bool { battery.map { $0.level <= 20 && !$0.charging } ?? false }

    private var accessibility: String {
        if let stale { return "\(name) \(stale.level) percent, last seen \(Self.age(stale.date))" }
        guard let battery else { return "\(name), no reading" }
        return "\(name) \(battery.level) percent" + (status.trimmingCharacters(in: .whitespaces).isEmpty ? "" : ", \(status)")
    }
}
