# Development Guide

## Project setup and validation

- KKBB is a native SwiftUI macOS app managed by `KKBB.xcodeproj`; the deployment target is macOS 14.0. There is no package manager or external dependency setup.
- Build from the repository root on macOS with Xcode:

  ```bash
  xcodebuild -project KKBB.xcodeproj -scheme KKBB \
    -destination 'platform=macOS,arch=arm64' build
  ```

- The shared scheme currently has no test target or test plan. Run the standalone mapping test when changing the chromatic keyboard:

  ```bash
  swiftc KKBB/Models/ChromaticKeyboard.swift Tests/ChromaticKeyboardTests.swift -o /tmp/kkbb-chromatic-tests
  /tmp/kkbb-chromatic-tests
  ```

- Run the standalone label test when changing keyboard note formatting:

  ```bash
  swiftc KKBB/Models/KeyboardNoteLabel.swift Tests/KeyboardNoteLabelTests.swift -o /tmp/kkbb-note-label-tests
  /tmp/kkbb-note-label-tests
  ```

- Run the standalone local MIDI routing test when changing built-in sound routing:

  ```bash
  swiftc KKBB/Pipeline/MIDIEvent.swift KKBB/Pipeline/LocalMIDIEventRouter.swift Tests/LocalMIDIEventRouterTests.swift -o /tmp/kkbb-local-midi-tests
  /tmp/kkbb-local-midi-tests
  ```

- Use the build as a baseline check; validate MIDI, keyboard-focus, and window behavior interactively on macOS when changing those areas.

## Source map

- `KKBB/Models/`: observable app state, keyboard modes, chords, pad/key configuration, profiles, and layout data.
- `KKBB/Views/`: SwiftUI interface, split by major screen or control.
- `KKBB/Services/`: macOS integration, including keyboard monitoring, CoreMIDI output, event monitoring, and layout file dialogs.
- `KKBB/Pipeline/`: MIDI event types, processor protocol, and event-processing chain.
- `KKBB/KKBBApp.swift`: app entry point and menu commands.

`AppState` is the shared observable state used by the views. Physical keyboard input is handled by `KeyboardMonitor`; MIDI events should flow through `MIDIPipeline` to `MIDIManager` rather than bypassing the pipeline.

## Change guidance

- Use LF line endings for all text files; `.gitattributes` enforces LF on checkout.
- This Xcode project explicitly lists Swift files in `KKBB.xcodeproj/project.pbxproj`. When adding a source file, add its file reference, group entry, build-file entry, and Sources build-phase entry; placing it in a source directory alone does not include it in the app target.
- Preserve note lifecycle behavior: release active notes and controllers when their triggering keys are released, the app loses focus, or a mode/state transition requires cleanup. Keep the existing panic/all-notes-off path available to prevent stuck notes.
- Layouts are persisted and exported as `.kkbb` or `.json`. Keep serialized layout compatibility in mind when changing layout/profile models.
- Treat `README.md` as a user-facing introduction, not a routine coding-task log. Update it when needed for user-facing behavior, shortcuts, build requirements, or release/install steps; put useful implementation guidance in this file instead.
