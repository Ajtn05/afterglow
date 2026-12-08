import SwiftUI

struct CycleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ColorCycle
    let onSave: (ColorCycle) -> Void

    init(cycle: ColorCycle, onSave: @escaping (ColorCycle) -> Void) {
        _draft = State(initialValue: cycle)
        self.onSave = onSave
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Custom Cycle")
                .font(.title2.bold())

            TextField("Cycle name", text: $draft.name)
                .textFieldStyle(.roundedBorder)

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(Array(draft.stops.enumerated()), id: \.element.id) { index, stop in
                        stopRow(index: index, stop: stop)
                    }
                }
            }
            .frame(height: 186)

            Button {
                let color = draft.stops.last?.color ?? LightColor(rawValue: 0xffffff)
                draft.stops.append(ColorCycle.Stop(color: color))
            } label: {
                Label("Add Color", systemImage: "plus")
            }

            Divider()

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    draft.name = trimmedName
                    onSave(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmedName.isEmpty || draft.stops.count < 2)
            }
        }
        .padding(22)
        .frame(width: 380)
    }

    private func stopRow(index: Int, stop: ColorCycle.Stop) -> some View {
        HStack(spacing: 10) {
            ColorPicker("Color \(index + 1)", selection: colorBinding(for: stop.id), supportsOpacity: false)
                .fixedSize()
            Spacer()
            Button {
                move(stop.id, by: -1)
            } label: {
                Image(systemName: "chevron.up")
            }
            .disabled(index == 0)
            .accessibilityLabel("Move color \(index + 1) up")

            Button {
                move(stop.id, by: 1)
            } label: {
                Image(systemName: "chevron.down")
            }
            .disabled(index == draft.stops.count - 1)
            .accessibilityLabel("Move color \(index + 1) down")

            Button {
                draft.stops.removeAll { $0.id == stop.id }
            } label: {
                Image(systemName: "minus.circle")
            }
            .disabled(draft.stops.count <= 2)
            .accessibilityLabel("Remove color \(index + 1)")
        }
        .buttonStyle(.borderless)
        .padding(8)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }

    private func colorBinding(for id: UUID) -> Binding<Color> {
        Binding {
            draft.stops.first { $0.id == id }?.color.display ?? .black
        } set: { color in
            guard let index = draft.stops.firstIndex(where: { $0.id == id }), let rgb = LightColor(color) else { return }
            draft.stops[index].color = rgb
        }
    }

    private func move(_ id: UUID, by offset: Int) {
        guard let index = draft.stops.firstIndex(where: { $0.id == id }),
              draft.stops.indices.contains(index + offset) else { return }
        draft.stops.swapAt(index, index + offset)
    }
}
