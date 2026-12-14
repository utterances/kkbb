import SwiftUI
import AppKit

struct KeyCapAssignment {
    let label: String
    let color: Color
    var detail: Text? = nil
    var isUnderlined: Bool = false
}

struct KeyCapSurface<Content: View>: View {
    let width: CGFloat
    let height: CGFloat
    let fill: Color
    let border: Color
    let borderWidth: CGFloat
    let shadowColor: Color
    let shadowRadius: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(fill)
                .overlay {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(border, lineWidth: borderWidth)
                }
                .shadow(color: shadowColor, radius: shadowRadius, x: 0, y: 1)

            content
        }
        .frame(width: width, height: height)
    }
}

struct KeyCapView: View {
    let width: CGFloat
    let height: CGFloat
    let fill: Color
    let border: Color
    let borderWidth: CGFloat
    let shadowColor: Color
    let shadowRadius: CGFloat
    let keyLabel: String
    let keyColor: Color
    let keyLabelWeight: Font.Weight
    let assignment: KeyCapAssignment?
    let assignmentWidth: CGFloat?
    let assignmentAlignment: Alignment
    let secondaryLabel: String?
    let secondaryColor: Color

    init(
        width: CGFloat,
        height: CGFloat,
        fill: Color,
        border: Color,
        borderWidth: CGFloat,
        shadowColor: Color,
        shadowRadius: CGFloat,
        keyLabel: String,
        keyColor: Color,
        keyLabelWeight: Font.Weight = .regular,
        assignment: KeyCapAssignment? = nil,
        assignmentWidth: CGFloat? = nil,
        assignmentAlignment: Alignment = .leading,
        secondaryLabel: String? = nil,
        secondaryColor: Color = .secondary
    ) {
        self.width = width
        self.height = height
        self.fill = fill
        self.border = border
        self.borderWidth = borderWidth
        self.shadowColor = shadowColor
        self.shadowRadius = shadowRadius
        self.keyLabel = keyLabel
        self.keyColor = keyColor
        self.keyLabelWeight = keyLabelWeight
        self.assignment = assignment
        self.assignmentWidth = assignmentWidth
        self.assignmentAlignment = assignmentAlignment
        self.secondaryLabel = secondaryLabel
        self.secondaryColor = secondaryColor
    }

    var body: some View {
        KeyCapSurface(
            width: width,
            height: height,
            fill: fill,
            border: border,
            borderWidth: borderWidth,
            shadowColor: shadowColor,
            shadowRadius: shadowRadius
        ) {
            ZStack(alignment: .topLeading) {
                if let assignment {
                    Text(assignment.label)
                        .underline(assignment.isUnderlined, color: assignment.color)
                        .font(.system(.body, design: .monospaced, weight: .semibold))
                        .foregroundStyle(assignment.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, 2)
                        .frame(width: assignmentWidth ?? width, height: height)
                        .frame(width: width, height: height, alignment: assignmentAlignment)

                    keyLabelView
                        .font(.system(.subheadline, weight: keyLabelWeight))
                        .foregroundStyle(keyColor.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
//                        .frame(width: max(0, (width - 4) / 2), height: max(0, height * 0.25 - 1), alignment: .leading)
                        .padding(.leading, 3)
                        .padding(.top, 2)

                    if let detail = assignment.detail {
                        detail
                            .font(.footnote)
                            .lineLimit(1)
                            .minimumScaleFactor(0.25)
//                            .frame(width: max(0, width - 4), height: height * 0.25)
                            .frame(width: width, height: height, alignment: .bottom)
                    }
                } else {
                    keyLabelView
                        .font(.system(.body, design: .rounded, weight: keyLabelWeight))
                        .foregroundStyle(keyColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.25)
//                        .frame(width: max(0, width - 4), height: height * 0.8)
                        .frame(width: width, height: height)
                }

                if let secondaryLabel {
                    Text(secondaryLabel)
                        .font(.footnote)
                        .foregroundStyle(secondaryColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
//                        .frame(width: max(0, (width - 4) / 2), height: max(0, height * 0.25 - 1), alignment: .trailing)
                        .padding(.trailing, 2)
                        .padding(.top, 2)
                        .frame(width: width, height: height, alignment: .topTrailing)
                }
            }
            .frame(width: width, height: height, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var keyLabelView: some View {
        if keyLabel.lowercased() == "delete" {
            Image(systemName: "delete.backward")
        } else {
            Text(keyLabel)
        }
    }
}

#Preview("Wide Chromatic Key") {
    KeyCapView(
        width: 90,
        height: 45,
        fill: .white.opacity(0.85),
        border: .black.opacity(0.45),
        borderWidth: 0.5,
        shadowColor: .black.opacity(0.2),
        shadowRadius: 1,
        keyLabel: "return",
        keyColor: .black,
        assignment: KeyCapAssignment(label: "G#", color: .black),
        assignmentWidth: 45
    )
    .padding()
}

private struct KeyCapPreviewExample: Identifiable {
    let id: String
    let label: String
    let note: String?
    let fill: Color
    let border: Color
    let borderWidth: CGFloat
    let foreground: Color
    let noteColor: Color
    let shadowColor: Color
    var detail: Text? = nil
    var isUnderlined: Bool = false
}

#Preview("Key Caps") {
    let examples: [KeyCapPreviewExample] = [
        .init(id: "Black", label: "G", note: "C#",
              fill: Color(nsColor: .darkGray), border: .black.opacity(0.45), borderWidth: 0.5,
              foreground: .white, noteColor: .white, shadowColor: .black.opacity(0.2)),
        .init(id: "White", label: "V", note: "C4",
              fill: .white.opacity(0.85), border: .black.opacity(0.45), borderWidth: 0.5,
              foreground: .black, noteColor: .black, shadowColor: .black.opacity(0.2), isUnderlined: true),
        .init(id: "Unassigned", label: "A", note: nil,
              fill: Color(nsColor: .controlBackgroundColor).opacity(0.40),
              border: .black.opacity(0.35), borderWidth: 0.5,
              foreground: .primary, noteColor: .primary, shadowColor: .black.opacity(0.15)),
        .init(id: "Assigned", label: "S", note: "C4",
              fill: Color(nsColor: .controlBackgroundColor).opacity(0.70),
              border: .accentColor.opacity(0.65), borderWidth: 0.5,
              foreground: .primary, noteColor: .cyan, shadowColor: .black.opacity(0.15),
              detail: Text("m7").foregroundColor(.secondary) + Text(" C10").foregroundColor(.purple)),
        .init(id: "Command", label: "D", note: "▶ START",
              fill: Color(nsColor: .controlBackgroundColor).opacity(0.70),
              border: .accentColor.opacity(0.65), borderWidth: 0.5,
              foreground: .primary, noteColor: .accentColor, shadowColor: .black.opacity(0.15)),
        .init(id: "CC", label: "F", note: "CC·MOM",
              fill: Color(nsColor: .controlBackgroundColor).opacity(0.70),
              border: .accentColor.opacity(0.65), borderWidth: 0.5,
              foreground: .primary, noteColor: .orange, shadowColor: .black.opacity(0.15))
    ]

    HStack(alignment: .top, spacing: 20) {
        ForEach(examples) { example in
            VStack(spacing: 8) {
                KeyCapView(
                    width: 47,
                    height: 45,
                    fill: example.fill,
                    border: example.border,
                    borderWidth: example.borderWidth,
                    shadowColor: example.shadowColor,
                    shadowRadius: 1,
                    keyLabel: example.label,
                    keyColor: example.foreground,
                    assignment: example.note.map {
                        KeyCapAssignment(
                            label: $0, color: example.noteColor,
                            detail: example.detail, isUnderlined: example.isUnderlined
                        )
                    }
                )
                Text(example.id)
                    .font(.caption)
            }

        }
    }
    .padding()
}
