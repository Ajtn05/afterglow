import SwiftUI

struct SolidColorPopover: View {
    @Binding var color: LightColor

    var body: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 9)
                .fill(color.display)
                .frame(height: 60)
                .overlay(alignment: .bottomTrailing) {
                    Text(String(format: "#%06X", color.rawValue))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .padding(5)
                        .background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 4))
                        .padding(6)
                }
                .accessibilityHidden(true)

            channel("Red", shift: 16)
            channel("Green", shift: 8)
            channel("Blue", shift: 0)
        }
        .padding(18)
        .frame(width: 280)
        .preferredColorScheme(.dark)
    }

    private func channel(_ name: String, shift: Int) -> some View {
        let value = Binding<Double> {
            Double((color.rawValue >> shift) & 255)
        } set: { newValue in
            let byte = Int(newValue.rounded())
            let mask = 255 << shift
            color = LightColor(rawValue: (color.rawValue & ~mask) | (byte << shift))
        }

        return VStack(spacing: 4) {
            HStack {
                Text(name)
                Spacer()
                Text("\(Int(value.wrappedValue))")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.system(size: 12, weight: .medium))
            .accessibilityHidden(true)

            PlainSlider(value: value, range: 0...255, step: 1, title: name)
                .frame(height: 20)
        }
    }
}
