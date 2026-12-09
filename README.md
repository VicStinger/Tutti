# Tutti

A tuner, drone and metronome for concert band. iPhone and iPad, iOS 17 or later.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-intune.png" width="24%" alt="Strobe tuner showing a note in tune">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-flat.png" width="24%" alt="Strobe tuner showing an alto sax that is flat">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-drone.png" width="24%" alt="Drone playing a pure B flat major chord">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-metronome.png" width="24%" alt="Metronome with a conductor's baton">
</p>

**[Download the latest IPA](https://github.com/VicStinger/Tutti/releases/latest)**

## What it does

**Tuner**
- A strobe disc: the bands turn clockwise when you're sharp, anticlockwise when you're flat, and stand still when you're in tune.
- Knows 19 band instruments. Pick yours and it shows the note as written on your part, with the concert pitch underneath.
- Says "Push in" or "Pull out", not just a number.
- Keeps six seconds of pitch history for long-tone practice.
- A = 415 to 466 Hz.

**Drone**
- Concert pitches laid out on the circle of fifths, with one-tap B♭, F and A.
- Unison, fifth, major or minor, in pure (just) or equal temperament, and it tells you how far to move the third.

**Metronome**
- 30 to 260 bpm. Drag the ruler, step, or tap the tempo.
- 2/4, 3/4, 4/4, cut time, 3/8, 6/8, 9/8, 12/8, and 5 and 7 meters with their groupings.
- Subdivisions, and a tap on any beat to accent or silence it.
- A baton conducts the pattern, drawn from the band's side or the podium.
- Keeps going while you read music in another app or lock the screen.

## Themes

Tap the paint palette at the top of any screen to change the look. A theme changes much more than the colors: the typeface, the shape of the buttons, the scenery, the strobe disc, the chord figure and the conductor's baton.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/sheet-metronome.png" width="32%" alt="Sheet Music theme, with a conductor's red and blue pencil for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/stadium-metronome.png" width="32%" alt="Friday Night theme, on a marching field">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/chalk-metronome.png" width="32%" alt="Chalkboard theme">
</p>
<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/pit-metronome.png" width="32%" alt="Pit Light theme, red on black">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/school-maroon-metronome.png" width="32%" alt="School Colors theme in maroon and gold">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/school-picker.png" width="32%" alt="The theme picker">
</p>

| Theme | The look |
| --- | --- |
| Concert Hall | Velvet and brass, with a corked baton. |
| Sheet Music | Ink on paper, the one light theme. An engraved disc and a conductor's red and blue pencil. |
| Friday Night | A marching field under the lights. A drum major's mace, and a football for the tuning needle. |
| Chalkboard | Slate, chalk dust and hand-drawn outlines. |
| Pit Light | Red on black, to keep your eyes adjusted in a dark pit. Only "in tune" turns amber. |
| School Colors | You pick two colors and the whole app is repainted in them. Pairs that would be hard to read are adjusted. |

## Install it

The IPA is not signed with an Apple developer certificate, so you sign it yourself when you install it.

1. Download `Tutti.ipa` from the [latest release](https://github.com/VicStinger/Tutti/releases/latest).
2. Install it with [Sideloadly](https://sideloadly.io), [AltStore](https://altstore.io) or [SideStore](https://sidestore.io) using your Apple ID.
3. On the phone, turn on **Settings > Privacy & Security > Developer Mode**, and if asked, trust your Apple ID under **Settings > General > VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days until you refresh or reinstall it.

## Build it

Open `Tutti.xcodeproj` in Xcode 16 or later, choose your team under Signing, and run.

Every push to `main` also builds on GitHub Actions: it runs the tests, publishes the IPA to a release, then opens the app in a simulator and saves the pictures above to the `screenshots` branch.

```
Core/        pitch detection, metronome timing, drone and conducting maths
App/         the SwiftUI app and audio engine
CoreTests/   tests for Core (swift test)
```

## Privacy

Pitch is worked out on your device. Nothing is recorded, and the app has no network code. The microphone is only open while the tuner is on screen.

## Credits

Music symbols are set in [Bravura](https://github.com/steinbergmedia/bravura) by Steinberg, under the SIL Open Font License ([copy](App/Fonts/Bravura-LICENSE.txt)).

# Vibecoded
