# Development Guide

## Setup and build

- KKBB is a native SwiftUI macOS app managed by `KKBB.xcodeproj`.
- The deployment target is macOS 14.0. The project has no package-manager dependencies.
- Build from the repository root on macOS:

  ```bash
  xcodebuild -project KKBB.xcodeproj -scheme KKBB \
    -destination 'platform=macOS,arch=arm64' build
  ```

## Validation

Use the Xcode build as the baseline check. Run the relevant standalone tests when changing one of the covered areas:

```bash
# Chromatic keyboard mapping
swiftc KKBB/Models/ChromaticKeyboard.swift Tests/ChromaticKeyboardTests.swift \
  -o /tmp/kkbb-chromatic-tests
/tmp/kkbb-chromatic-tests

# Keyboard note labels
swiftc KKBB/Models/KeyboardNoteLabel.swift Tests/KeyboardNoteLabelTests.swift \
  -o /tmp/kkbb-note-label-tests
/tmp/kkbb-note-label-tests

# Local built-in sound routing
swiftc KKBB/Pipeline/MIDIEvent.swift \
  KKBB/Pipeline/LocalMIDIEventRouter.swift \
  Tests/LocalMIDIEventRouterTests.swift \
  -o /tmp/kkbb-local-midi-tests
/tmp/kkbb-local-midi-tests
```

The shared scheme currently has no test target or test plan. Validate MIDI, keyboard focus, and window-state changes interactively on macOS.

## Change constraints

- Use LF line endings.
- Keep new Swift source files in the `KKBB` target: `KKBB.xcodeproj/project.pbxproj` explicitly lists file references and Sources build-phase membership.
- Preserve note cleanup when a key is released or the app, mode, profile, or layout loses its active state. Never remove the panic/all-notes-off path.
- Keep persisted `.kkbb` and `.json` layouts backward compatible when changing serialized models.
- Send MIDI behavior through the existing event pipeline rather than bypassing output and cleanup logic.
- Keep `README.md` focused on installation, setup, and user workflows. Put implementation and contributor guidance here instead of in the README.
