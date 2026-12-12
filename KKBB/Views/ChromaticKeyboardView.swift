import SwiftUI
import AppKit

struct ChromaticKeyboardView: View {
    @Bindable var appState: AppState
    @State private var mouseKeys: Set<UInt16> = []

    var body: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 3
            let unit = max(10, min((geometry.size.width - 35) / 13.75,
                                   (geometry.size.height - 18) / 4))

            VStack(alignment: .leading, spacing: spacing) {
                ForEach(Array(ChromaticKeyboard.rows.enumerated()), id: \.offset) { row, keys in
                    HStack(spacing: spacing) {
                        ForEach(keys) { key in
                            keyView(key, size: unit - spacing)
                        }
                    }
                    .padding(.leading, CGFloat(row) * unit * 0.25)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .focusable(false)
        .onDisappear {
            for keyCode in mouseKeys {
                KeyboardMonitor.shared.releaseChromaticKey(keyCode)
            }
            mouseKeys.removeAll()
        }
    }

    private func keyView(_ key: ChromaticKey, size: CGFloat) -> some View {
        let note = ChromaticKeyboard.note(for: key, system: appState.chromaticSystem,
                                          octave: appState.octave, transpose: appState.chromaticTranspose,
                                          position: appState.chromaticPosition)
        let isBlack = note.map { [1, 3, 6, 8, 10].contains(Int($0) % 12) } ?? false
        let isActive = note.map { appState.activeNotes.contains($0) } ?? false
        let isRoot = note.map { appState.pressedRootNotes.contains($0) } ?? false

        return ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(note == nil ? Color.secondary.opacity(0.1) :
                        isActive ? Color.accentColor.opacity(isRoot ? 0.85 : 0.45) :
                        isBlack ? Color(nsColor: .darkGray) : Color.white.opacity(0.85))
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(note == 60 ? Color.accentColor : Color.black.opacity(0.45),
                                lineWidth: note == 60 ? 2 : 0.5)
                }
                .shadow(color: .black.opacity(0.2), radius: 1, y: 1)

            VStack(spacing: 2) {
                Text(key.label)
                    .font(.system(size: max(8, min(13, size * 0.27)), weight: .semibold, design: .rounded))
                Text(note.map { MIDIManager.noteName(for: $0) } ?? "—")
                    .font(.system(size: max(7, min(10, size * 0.21)), weight: .medium, design: .monospaced))
            }
            .foregroundStyle(note == nil ? Color.secondary.opacity(0.5) :
                                (isBlack || isActive) ? Color.white : Color.black)
            .lineLimit(1)
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard note != nil, (NSEvent.pressedMouseButtons & 1) != 0,
                          mouseKeys.insert(key.keyCode).inserted else { return }
                    NSApp.keyWindow?.makeFirstResponder(nil)
                    KeyboardMonitor.shared.pressChromaticKey(key.keyCode)
                }
                .onEnded { _ in
                    mouseKeys.remove(key.keyCode)
                    KeyboardMonitor.shared.releaseChromaticKey(key.keyCode)
                }
        )
        .help(note.map { "\(key.label): \(MIDIManager.noteName(for: $0))" } ?? "\(key.label): outside MIDI range")
    }
}
