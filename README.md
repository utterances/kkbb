# KKBB - KeyKeyBoardBoard Chromatic

KKBB Chromatic turns your Mac keyboard into a powerful, highly customizable virtual MIDI controller. Featuring chromatic button accordion, piano, pad-grid, and customizable computer-keyboard layouts.

> This project is a fork of [kkbb](https://github.com/Igazine/kkbb)

> **Download**: Binaries for Apple Silicon Macs (macOS 14 or later) are available on [GitHub Releases](https://github.com/utterances/kkbb/releases). Alternatively, you can build from source following the [instructions below](#building-from-source).

## Screenshots

### Chromatic Button Accordion
![Chromatic mode](screenshots/chromatic.png)

### Piano

![Piano mode](screenshots/piano.png)

### Pad grid

![4x4 pad grid](screenshots/grid.png)

### Computer keyboard

![Computer keyboard mode](screenshots/keyboard.png)

### Compact workspace

![Compact controller](screenshots/compact.png)


## Highlights

- **Work with any DAW:** Creates `KKBB Virtual Output` automatically and supports connected MIDI destinations without requiring IAC. Works with Ableton Live, Logic Pro, Reaper, Bitwig Studio, FL Studio, GarageBand, etc.
- **Four layouts:** Chromatic accordion (C, B system), piano, 4x4 pads, and a configurable computer keyboard.
- **Flexible workspace:** Full, compact, and micro views, plus a live MIDI event monitor.
- **Expressive controls:** Velocity, pitch bend, modulation, sustain, one-shot triggers, chord/scales, and eight assignable CC knobs.
- **Custom routing:** Per-pad and per-key MIDI channel and destination overrides.
- **Portable layouts:** Save complete pad, keyboard, and modifier-layer setups as `.kkbb` or `.json`.
- **Hardware MIDI Routing**: Direct output selection for external hardware synths, USB-MIDI interfaces, and software endpoints.
- **Polyphonic with OS Repeat Suppression**: Play chords fluidly while suppressing macOS key auto-repeat to avoid duplicate Note-On triggers.
- **Native and lightweight:** Built with Swift and SwiftUI for Apple Silicon Macs.

<!--## Install-->
<!---->
<!--KKBB requires an Apple Silicon Mac running macOS 14 or later.-->
<!---->
<!--1. Download the latest macOS app from [GitHub Releases](https://github.com/utterances/kkbb/releases).-->
<!--2. Unzip it and move `KKBB.app` to Applications.-->
<!--3. If Gatekeeper blocks the app, Control-click it, choose **Open**, and confirm. On newer macOS versions, you can also approve it under **System Settings > Privacy & Security**.-->

## Play

1. Open KKBB and choose a performance mode.
2. Keep KKBB focused while using the computer keyboard. The full, compact, and micro views provide different ways to keep it on screen.
3. Select **KKBB Virtual Output** as a MIDI input in your DAW or instrument. You can also select a connected hardware or software MIDI destination directly in KKBB.
4. Use **Panic** or `⌘.` whenever you need to stop all active notes.

KKBB creates its virtual MIDI output automatically; no IAC driver setup is required.

## Performance modes

### Chromatic Accordion

- Play four-row chromatic button layout on your keyboard. In extended mode this is equivalent to a 36-note, 3 octave instrument, the most efficient way to make use of standard Mac laptop keyboard.
- Switch between C and B systems.
- Shift the C position left or right by up to five keys.

### Piano

- Classic piano layout, choose a one-row layout or a two-row layout spanning up to more than two octaves.
- Display piano keys or computer keyboard.
- Vertical mouse position on a piano key controls velocity from 1 to 127.
- Drag across keys for glissandos.
- Right-click a white or black key to override its chord or scale assignment.

### 4x4 Pad Grid

- Use 16 pads per bank across seven independent banks, for 112 total pads.
- Trigger pads by their assigned hot-keys even when another bank is visible.
- Assign each pad a name, hot-key, note, octave, chord/scale, transport command, CC action, MIDI channel, and destination.
- Use Momentary, Toggle, or Trigger behavior for custom CC buttons.
- Supported transport actions include MIDI Start, Stop, Continue, and MMC Play, Stop, Pause, Record, Rewind, and Fast Forward.

### Computer Keyboard

- View either a MacBook-style 75% layout or a full 101-key layout.
- Assign keys to notes, chords, MIDI transport commands, or CC controls.
- Maintain independent Base, Shift, and Option performance layers.
- Hold Shift or Option to preview and play that layer without changing the selected layer.
- Click and hold an on-screen key to trigger it for the duration of the press.
- Override a key's MIDI channel and destination, or copy its Base-layer assignment to another layer.
- Assigned keys show their action and routing details; unassigned configurable keys still provide visual press feedback without sending MIDI.

### Performance views and monitor

- **Full Workstation** (`⌥⌘1`) displays the full performance interface.
- **Compact Controller** (`⌥⌘2`) keeps velocity, pitch/modulation, octave, and rotary controls available in a low-profile view.
- **Micro HUD** (`⌥⌘3`) provides a small focus pad, activity indicators, octave and channel controls, state switching, and Panic.
- The **MIDI Event Monitor** (`⌥⌘M`) can expand from a compact status strip into a rolling event log. It shows event type, channel, parameters, raw MIDI bytes, timestamp, and destination.

## Performance controls

- Route globally or override the MIDI channel and destination on individual pads and keyboard keys.
- Set velocity, pitch bend, modulation, sustain, and one-shot behavior from the control strip.
- Use 12 configurable chord and scale pads for quick harmonization.
- Assign eight rotary controls to commonly used or custom MIDI CC messages.
- Right-click piano keys, pads, keyboard keys, or knobs to customize them.
- Save complete setups as `.kkbb` or `.json` layout files.

Turn on **System MIDI Sound** to hear the macOS synthesizer as you play. MIDI output continues normally, so disable the built-in sound when you are already monitoring an external instrument.

### Chord and scale strip

The 12 performance pads provide chord and scale harmonization relative to the note you play:

- Click an inactive pad to enable it; click it again to return to single notes.
- Remap the default `F1`–`F12` hot-keys in Settings or by right-clicking a pad.
- Choose from 14 standard chord voicings and 20 Bitwig-style scales and modes.

## Default key bindings

### Navigation, dynamics, and commands

| Action | Shortcut | Description |
| --- | --- | --- |
| Octave / Bank +1 | `↑` or `*` | Raises the active octave or bank |
| Octave / Bank -1 | `↓` or `/` | Lowers the active octave or bank |
| Velocity +1 / -1 | `→` / `←` | Adjusts fixed keyboard velocity by 1 |
| Velocity +10 / -10 | `Shift` + `→` / `←` | Adjusts fixed keyboard velocity by 10 |
| Chromatic transpose | `Option` + `↑` / `↓` | Transposes by one semitone in Chromatic Accordion mode |
| Sustain | `Space` | Sends momentary sustain in piano modes unless the key is assigned elsewhere |
| Chord pads 1–12 | `F1`–`F12` | Toggles the configured chord or scale |
| Full / Compact / Micro view | `⌥⌘1` / `⌥⌘2` / `⌥⌘3` | Changes the workspace presentation |
| Expand Event Monitor | `⌥⌘M` | Shows or hides the expanded MIDI log |
| New Layout | `⌘N` | Resets custom pad and keyboard assignments and chromatic settings |
| Open Layout | `⌘O` | Opens a `.kkbb` or `.json` layout |
| Save Layout | `⌘S` | Saves the current layout |
| Save Layout As | `⇧⌘S` | Saves a new layout file |
| Settings | `⌘,` | Opens settings and profiles |
| Panic | `⌘.` | Sends All Notes Off and resets active sound state |

In Chromatic Accordion mode, `/` is playable; use the arrow keys or octave bar to change octaves.

If macOS intercepts F11 for Show Desktop, disable that system shortcut under **System Settings > Keyboard > Keyboard Shortcuts > Mission Control**, or grant KKBB Accessibility access.

## Building from source

KKBB requires macOS 14 or later, an Apple Silicon Mac, and Xcode 15 or later.

Clone the repository and open the project:

```bash
git clone https://github.com/utterances/kkbb.git
cd kkbb
open KKBB.xcodeproj
```

Select the **KKBB** scheme and press `⌘R`, or build from Terminal:

```bash
xcodebuild -project KKBB.xcodeproj -scheme KKBB \
  -destination 'platform=macOS,arch=arm64' build
```

For a Release build in the local `build` directory:

```bash
xcodebuild -project KKBB.xcodeproj -scheme KKBB \
  -configuration Release -derivedDataPath ./build build
```

See [AGENTS.md](AGENTS.md) for validation and contribution requirements.

## MIDI architecture

KKBB separates musical input from MIDI transmission through an intermediate event pipeline:

```
[Physical Keyboard / Mouse Drag / Chord Pads]
                     │
                     ▼
             [KeyboardMonitor]
                     │ (Dispatches MIDIEvent)
                     ▼
              [MIDIPipeline] ◄── [Processors Chain: Scales, Transpose, Chords]
                     │
                     ▼ (Conforms to MIDIEventReceiver)
               [MIDIManager]
                     │
        ┌────────────┼──────────────────────────┐
        ▼            ▼                          ▼
 [Virtual Source] [Optional DLS Synth]   [Hardware / DAW Endpoints]
```

The pipeline sends to the `KKBB Virtual Output` CoreMIDI source, connected hardware or software destinations, and optionally the macOS MIDI synthesizer. Keeping event processing centralized also gives mode changes, focus loss, and Panic a consistent note-cleanup path.

## License

KKBB is open-source software licensed under the [MIT License](LICENSE).
