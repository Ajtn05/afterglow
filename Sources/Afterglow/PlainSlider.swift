import AppKit
import SwiftUI

struct PlainSlider: NSViewRepresentable {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var step = 0.01
    let title: String

    func makeNSView(context: Context) -> NSSlider {
        let slider = NSSlider(value: value, minValue: range.lowerBound, maxValue: range.upperBound,
                              target: context.coordinator, action: #selector(Coordinator.changed(_:)))
        slider.sliderType = .linear
        slider.controlSize = .small
        slider.isContinuous = true
        slider.numberOfTickMarks = 0
        slider.setAccessibilityLabel(title)
        slider.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return slider
    }

    func updateNSView(_ slider: NSSlider, context: Context) {
        context.coordinator.parent = self
        slider.minValue = range.lowerBound
        slider.maxValue = range.upperBound
        slider.doubleValue = value
        slider.setAccessibilityLabel(title)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject {
        var parent: PlainSlider

        init(_ parent: PlainSlider) {
            self.parent = parent
        }

        @objc func changed(_ sender: NSSlider) {
            let snapped = parent.range.lowerBound
                + ((sender.doubleValue - parent.range.lowerBound) / parent.step).rounded() * parent.step
            parent.value = min(parent.range.upperBound, max(parent.range.lowerBound, snapped))
        }
    }
}
