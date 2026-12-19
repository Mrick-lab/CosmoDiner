import Foundation

/// 1234 -> "1.23K $", 5_600_000 -> "5.60M $"
func formatMoney(_ value: Double) -> String {
    if value.isInfinite || value.isNaN { return "∞ $" }
    let units = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc"]
    var v = value
    var i = 0
    while v >= 1000 && i < units.count - 1 {
        v /= 1000
        i += 1
    }
    if i == 0 {
        return String(format: "%.0f $", v)
    }
    let number: String
    if v < 10 {
        number = String(format: "%.2f", v)
    } else if v < 100 {
        number = String(format: "%.1f", v)
    } else {
        number = String(format: "%.0f", v)
    }
    return number + units[i] + " $"
}

func formatSeconds(_ t: Double) -> String {
    String(format: "%.1f s", t)
}
