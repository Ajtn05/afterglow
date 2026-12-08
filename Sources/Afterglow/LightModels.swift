import AppKit
import SwiftUI

enum LightMode: String, CaseIterable, Identifiable {
    case color = "Color"
    case white = "White"
    case disco = "Disco"
    case custom = "Custom"

    var id: Self { self }

    var title: String {
        self == .disco ? "Multicolor" : rawValue
    }

    var cyclesColors: Bool {
        self == .disco || self == .custom
    }
}

struct LightColor: RawRepresentable, Codable, Equatable {
    let rawValue: Int

    init(rawValue: Int) {
        self.rawValue = rawValue
    }

    init?(_ color: Color) {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }

        func byte(_ value: CGFloat) -> Int {
            Int((min(1, max(0, value)) * 255).rounded())
        }

        self.init(rawValue: (byte(rgb.redComponent) << 16) | (byte(rgb.greenComponent) << 8) | byte(rgb.blueComponent))
    }

    var display: Color {
        Color(red: red, green: green, blue: blue)
    }

    func blended(to other: LightColor, fraction: Double) -> Color {
        Color(
            red: red + (other.red - red) * fraction,
            green: green + (other.green - green) * fraction,
            blue: blue + (other.blue - blue) * fraction
        )
    }

    private var red: Double { channel(16) }
    private var green: Double { channel(8) }
    private var blue: Double { channel(0) }

    private func channel(_ shift: Int) -> Double {
        Double((rawValue >> shift) & 0xff) / 255
    }
}

struct ColorCycle: Codable, Equatable, Identifiable {
    struct Stop: Codable, Equatable, Identifiable {
        var id = UUID()
        var color: LightColor
    }

    var id = UUID()
    var name = ""
    var stops = [
        Stop(color: LightColor(rawValue: 0xff4e9a)),
        Stop(color: LightColor(rawValue: 0x45bcff))
    ]

    func color(at position: Double) -> Color {
        guard !stops.isEmpty else { return .black }

        let step = position.truncatingRemainder(dividingBy: Double(stops.count))
        let index = Int(step)
        return stops[index].color.blended(
            to: stops[(index + 1) % stops.count].color,
            fraction: step - Double(index)
        )
    }
}

struct WhiteBalance {
    static let temperatures: ClosedRange<Double> = 2200...10000
    static let neutral = 6500.0

    let temperature: Double
    let tint: Double

    var color: Color {
        // The neutral point is display white. The range blends toward amber and blue.
        let warm = max(0, (Self.neutral - temperature) / (Self.neutral - Self.temperatures.lowerBound))
        let cool = max(0, (temperature - Self.neutral) / (Self.temperatures.upperBound - Self.neutral))
        let green = max(0, -tint) * 0.24
        let magenta = max(0, tint) * 0.24

        return Color(
            red: (1 - cool * 0.30) * (1 - green),
            green: (1 - warm * 0.36 - cool * 0.14) * (1 - magenta),
            blue: (1 - warm * 0.64) * (1 - green)
        )
    }
}

enum LightPalette: String, CaseIterable, Identifiable {
    case disco = "Disco"
    case electric = "Electric"
    case warm = "Warm"

    var id: Self { self }

    func color(at position: Double) -> Color {
        let hues: [Double]
        switch self {
        case .disco: hues = [0.84, 0.99, 0.13, 0.34, 0.51, 0.66]
        case .electric: hues = [0.49, 0.59, 0.71, 0.83, 0.67]
        case .warm: hues = [0.96, 0.04, 0.12, 0.06]
        }

        let step = position.truncatingRemainder(dividingBy: Double(hues.count))
        let index = Int(step)
        let start = hues[index]
        let end = hues[(index + 1) % hues.count]
        let distance = (end - start + 1.5).truncatingRemainder(dividingBy: 1) - 0.5
        let hue = (start + distance * (step - Double(index)) + 1).truncatingRemainder(dividingBy: 1)
        return Color(hue: hue, saturation: 0.87, brightness: 1)
    }
}

struct Playback {
    private(set) var isPlaying = true
    private(set) var speed = 0.5
    private var anchor = ProcessInfo.processInfo.systemUptime
    private var colorPosition = 0.0

    func position(at time: TimeInterval) -> Double {
        let elapsed = isPlaying ? max(0, time - anchor) : 0
        return colorPosition + elapsed * speed * 2
    }

    mutating func setSpeed(_ value: Double) {
        reanchor()
        speed = value
    }

    mutating func toggle() {
        reanchor()
        isPlaying.toggle()
    }

    mutating func restart() {
        colorPosition = 0
        anchor = ProcessInfo.processInfo.systemUptime
    }

    private mutating func reanchor() {
        let now = ProcessInfo.processInfo.systemUptime
        colorPosition = position(at: now)
        anchor = now
    }
}
