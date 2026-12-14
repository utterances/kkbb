import SwiftUI
import AppKit

struct ChromaticKeyboardView: View {
    @Bindable var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var mouseKeys: Set<UInt16> = []

    var body: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 6
            let unit = max(10, min((geometry.size.width - 35) / CGFloat(ChromaticKeyboard.totalWidthUnits),
                                   (geometry.size.height - 18) / 4))

            VStack(alignment: .leading, spacing: spacing) {
                ForEach(Array(ChromaticKeyboard.rows.enumerated()), id: \.offset) { _, keys in
                    HStack(spacing: spacing) {
                        ForEach(keys) { key in
                            keyView(
                                key,
                                width: CGFloat(ChromaticKeyboard.keyWidthUnits(for: key)) * unit - spacing,
                                height: unit - spacing
                            )
                        }
                    }
                }
            }
            .background {
                octaveBackground(unit: unit, spacing: spacing)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .animation(.default, value: appState.chromaticSystem)
        .animation(.default, value: appState.keyboardRange)
        .focusable(false)
        .onDisappear {
            for keyCode in mouseKeys {
                KeyboardMonitor.shared.releaseChromaticKey(keyCode)
            }
            mouseKeys.removeAll()
        }
    }

    private func octaveBackground(unit: CGFloat, spacing: CGFloat) -> some View {
        Canvas { context, _ in
            var path = Path()
            let radius = min(6, unit / 4)
            var rowRects: [[CGRect]] = []
            for (row, keys) in ChromaticKeyboard.rows.enumerated() {
                var rects: [CGRect] = []
                var previousColumn: Int?
                for key in keys {
                    guard ChromaticKeyboard.isHighlightedOctave(
                        for: key, system: appState.chromaticSystem,
                        position: appState.chromaticPosition, range: appState.keyboardRange
                    ) == true else { continue }

                    let rect = CGRect(
                        x: CGFloat(ChromaticKeyboard.keyXUnits(for: key)) * unit + spacing / 2,
                        y: CGFloat(row) * unit + spacing / 2,
                        width: CGFloat(ChromaticKeyboard.keyWidthUnits(for: key)) * unit,
                        height: unit
                    )
                    path.addRoundedRect(in: rect, cornerSize: CGSize(width: radius, height: radius))
                    if previousColumn == key.column - 1 {
                        path.addRect(CGRect(x: rect.minX - radius, y: rect.minY, width: radius * 2, height: unit))
                    }
                    rects.append(rect)
                    previousColumn = key.column
                }
                rowRects.append(rects)
            }
            for row in 1..<rowRects.count {
                for upper in rowRects[row - 1] {
                    for lower in rowRects[row] {
                        let left = max(upper.minX, lower.minX)
                        let right = min(upper.maxX, lower.maxX)
                        if left < right {
                            path.addRect(CGRect(x: left, y: lower.minY - radius, width: right - left, height: radius * 2))
                        }
                    }
                }
            }
            // Filling after the stroke hides borders between neighboring keys.
//            context.stroke(path, with: .color(Color(.darkGray)), lineWidth: 1)
            context.fill(path, with: .color(colorScheme == .light ? Color(.lightGray).opacity(0.6) : .black))
        }
        .padding(-spacing)
        .allowsHitTesting(false)
    }

    private func keyView(_ key: ChromaticKey, width: CGFloat, height: CGFloat) -> some View {
        let isPlayable = ChromaticKeyboard.isPlayable(key, range: appState.keyboardRange)
        let isHiddenLabel = ChromaticKeyboard.alwaysUnassignedKeyCodes.contains(key.keyCode)
        let note = ChromaticKeyboard.note(for: key, system: appState.chromaticSystem,
                                          octave: appState.octave, transpose: appState.chromaticTranspose,
                                          position: appState.chromaticPosition, range: appState.keyboardRange)
        let isBlack = note.map { ChromaticKeyboard.isBlackKey(for: $0, transpose: appState.chromaticTranspose) } ?? false
        let isActive = note.map { appState.activeNotes.contains($0) } ?? false
        let isRoot = note.map { appState.pressedRootNotes.contains($0) } ?? false
        let textColor: Color = !isPlayable ? Color.secondary.opacity(0.6) :
            note == nil ? Color.secondary.opacity(0.5) :
        (isBlack || isActive) ? .white.opacity(0.2) : .black
        let fill: Color = !isPlayable ? .clear :
            note == nil ? .secondary.opacity(0.1) :
            isActive ? Color.accentColor.opacity(isRoot ? 0.85 : 0.45) :
        isBlack ? Color(.darkGray) : Color(.lightGray)
        let border: Color = !isPlayable ? Color.secondary.opacity(0.45) : Color.black.opacity(0.45)
        let shadowColor: Color = !isPlayable ? .clear : Color.black.opacity(0.2)
        let shadowRadius: CGFloat = !isPlayable ? 0 : 1
        let helpText: String = !isPlayable ? "" :
            note.map { "\(key.label): \(MIDIManager.noteName(for: $0))" } ?? "\(key.label): outside MIDI range"

        return KeyCapView(
            width: width,
            height: height,
            fill: fill,
            border: border,
            borderWidth: 0.5,
            shadowColor: shadowColor,
            shadowRadius: shadowRadius,
            keyLabel: isHiddenLabel ? "" : key.label,
            keyColor: textColor,
            keyLabelWeight: isActive ? .semibold : .regular,
            assignment: note.map {
                KeyCapAssignment(
                    label: KeyboardNoteLabel.format(MIDIManager.noteName(for: $0)),
                    color: textColor,
                    isUnderlined: ChromaticKeyboard.isBottomRowC(key, note: $0, transpose: appState.chromaticTranspose)
                )
            },
            assignmentWidth: height,
            assignmentAlignment: key.keyCode == 56 ? .trailing : .leading
        )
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
        .help(helpText)
    }
}
