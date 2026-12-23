# Tutti

A tuner, drone, metronome and sheet music editor for concert band. iPhone and iPad, iOS 17 or later.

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
- A pitch report: how sharp or flat you tend to play each note, so you know which ones to work on.
- A = 415 to 466 Hz.

**Drone**
- Concert pitches laid out on the circle of fifths, with one-tap B♭, F and A.
- Unison, fifth, major or minor, in pure (just) or equal temperament, and it tells you how far to move the third.

**Metronome**
- 30 to 260 bpm. Drag the ruler, step, or tap the tempo.
- 2/4, 3/4, 4/4, cut time, 3/8, 6/8, 9/8, 12/8, and 5 and 7 meters with their groupings.
- Subdivisions, and a tap on any beat to accent or silence it.
- A baton conducts the pattern, drawn from the band's side or the podium.
- A speed builder: start slow and the tempo climbs a few beats every few bars, exactly on the bar line, until it reaches your goal.
- Keeps going while you read music in another app or lock the screen.

**Compose**
- Write your own music on a real staff, and play it back. Scores are saved on your device.
- Three ways to put notes in: type them by letter, tap them onto the staff, or pick notes to change them.
- Note values from whole to 64th, dotted notes and triplets, rests, ties and chords.
- Dynamics from *ppp* to *fff* and *sfz*, crescendo and diminuendo hairpins, slurs, staccato, staccatissimo, tenuto, accent, marcato, trill, breath mark and fermata. Playback follows them.
- Several parts, each for its own band instrument, clef and sound, with key and time signatures, pickup bars and tempo.
- B♭, E♭ and F instruments read their own key, as on a real band part. Copy a part to another instrument and it is transposed for you.
- Loop, metronome click, count in, and a playhead that follows along.
- Print the full score or one player's part, or send it as a PDF.
- Send a score as a MIDI file or a Tutti score, and import one back.
- The page is dressed in whichever theme you use, or switch to white paper.

**Widgets**
- *Tune-up notes*: the notes your band tunes to, written for your instrument. A B♭ clarinet sees C, G and B. Tap a note and the app opens with that pitch droning.
- *Metronome tempos*: a few tempos to tap, each one starting the metronome. Write `80>120` for a speed builder.
- Home screen (small and medium) and lock screen (circular, rectangular and inline). Both can wear any of the nineteen themes.

## Compose

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-compose.png" width="24%" alt="A score being typed, with the note keys below the page">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-compose-triplet.png" width="24%" alt="Typing triplets">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-compose-marks.png" width="24%" alt="Adding articulations to a picked note">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/sheet-compose-spans.png" width="24%" alt="Hairpins and slurs in the Sheet Music theme">
</p>

For a triplet, choose a note value and press the **3** beside the dot. The first note makes the whole triplet, with rests to fill in. For dynamics and articulations, pick a note and open **Edit**, then **Marks** (the **Marks** key while typing goes straight to the last note). For a hairpin or a slur, pick the first note, turn on **Range** and pick the last one.

For a PDF, open the **…** menu above the page and choose **Share or export**. To give a part to another player, tap the title for the score settings and choose **Copy a part for another instrument**.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-compose-share.png" width="24%" alt="Sharing a score as a PDF, for everyone or for one player">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/compose-pdf-part.png" width="24%" alt="A printed alto sax part">
</p>

## Pitch report

Hold long tones with the tuner open and Tutti fills in your tendency chart: how sharp or flat each note has been, as written for your instrument. Tap the chart button beside the strobe disc to see it. Only notes you hold are counted, and recent playing counts most.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-report.png" width="24%" alt="The pitch report for an alto sax, low notes flat and high notes sharp">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/sheet-report.png" width="24%" alt="The pitch report in the Sheet Music theme">
</p>

## Widgets and the speed builder

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-widgets.png" width="24%" alt="Tune-up and tempo widgets, home screen and lock screen sizes, in Concert Hall">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/sheet-widgets.png" width="24%" alt="The same widgets in Sheet Music">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-speed.png" width="24%" alt="Metronome with the speed builder climbing from 96 to 132">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-speedsheet.png" width="24%" alt="The speed builder settings">
</p>

To add a widget, touch and hold the home screen, tap the plus button and search for Tutti. Touch and hold the widget, then choose Edit Widget to pick your instrument, your tempos and its look. A widget cannot see the app's own settings, so each one keeps its own.

The widgets open the app with a link, and you can use the same links from Shortcuts or a web page:

| Link | What it does |
| --- | --- |
| `tutti://tuner` | Opens the tuner. |
| `tutti://drone?pitch=10&octave=3` | Drones a note in concert pitch. `pitch` is 0 for C to 11 for B, so 10 is B♭. |
| `tutti://metronome?bpm=96&meter=3/4` | Starts the metronome. |
| `tutti://metronome?bpm=80&goal=120&step=4&every=4` | Starts a speed builder: from 80 to 120, 4 bpm more every 4 bars. |

## Themes

Tap the paint palette at the top of any screen to change the look. A theme changes much more than the colors: the interface, the shape of the buttons, the scenery, the strobe disc, the chord figure and the conductor's baton.

The picker keeps two kinds of theme apart. **Band** has the six themes made for a band room. **Seasonal** has thirteen for holidays and seasons, in two groups: Holidays and Seasons. The theme that fits today's date gets an *In season* badge, but any theme can be used at any time. Hanukkah follows the Hebrew calendar, so its badge moves from year to year.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-picker.png" width="32%" alt="The theme picker, starting with the Band themes">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-picker-holidays.png" width="32%" alt="The Seasonal section of the theme picker, with the Holidays group">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hall-picker-seasons.png" width="32%" alt="The Seasons group of the theme picker">
</p>

At the very bottom of the picker is **App icon**. Every one of the nineteen themes has its own icon for your home screen, and you can pick any of them, whatever theme the app is wearing. Each is the strobe disc and baton dressed in that theme: its colors, its dial, its emblem in the middle and its baton. Concert Hall's is the icon the app comes with. iOS shows a short notice when the icon changes.

<p>
  <img src="docs/app-icons.png" width="64%" alt="The nineteen app icons, one for every theme">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hanukkah-picker-icons.png" width="24%" alt="The App icon section at the bottom of the theme picker, with the Hanukkah icon chosen">
</p>

### Band themes

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/sheet-metronome.png" width="32%" alt="Sheet Music theme, with a conductor's red and blue pencil for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/stadium-metronome.png" width="32%" alt="Friday Night theme, on a marching field">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/chalk-metronome.png" width="32%" alt="Chalkboard theme">
</p>
<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/pit-metronome.png" width="32%" alt="Pit Light theme, red on black">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/school-maroon-metronome.png" width="32%" alt="School Colors theme in maroon and gold">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/school-picker.png" width="32%" alt="The theme picker with School Colors chosen, showing the two color pickers">
</p>

| Theme | The look |
| --- | --- |
| Concert Hall | Velvet and brass, with a corked baton. |
| Sheet Music | Ink on paper, a light theme. An engraved disc and a conductor's red and blue pencil. |
| Friday Night | A marching field under the lights. A drum major's mace, and a football for the tuning needle. |
| Chalkboard | Slate, chalk dust and hand-drawn outlines. |
| Pit Light | Red on black, to keep your eyes adjusted in a dark pit. Only "in tune" turns amber. |
| School Colors | You pick two colors and the whole app is repainted in them. Pairs that would be hard to read are adjusted. |

### Seasonal themes: Holidays

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/valentine-metronome.png" width="32%" alt="Valentine's Day theme, with Cupid's arrow for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/stpatrick-metronome.png" width="32%" alt="St. Patrick's Day theme, with a shamrock wand for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/easter-metronome.png" width="32%" alt="Easter theme, with a carrot for a baton">
</p>
<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/july4-metronome.png" width="32%" alt="Fourth of July theme, with a sparkler for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/halloween-metronome.png" width="32%" alt="Halloween theme, with a bone for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/thanksgiving-metronome.png" width="32%" alt="Thanksgiving theme, with a turkey feather for a baton">
</p>
<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/hanukkah-metronome.png" width="32%" alt="Hanukkah theme, with a candle for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/christmas-metronome.png" width="32%" alt="Christmas theme, with a candy cane for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/newyear-metronome.png" width="32%" alt="New Year's theme, with a party wand for a baton">
</p>

| Theme | The look |
| --- | --- |
| Valentine's Day | Blush paper with pressed hearts and lace. Scalloped buttons, and Cupid's arrow for a baton. Light. |
| St. Patrick's Day | Clover and gold coins, a rainbow over the hills and a pot of gold. A shamrock wand. Light. |
| Easter | Lavender sky, dyed eggs, wild flowers and spring grass. A carrot for a baton. Light. |
| Fourth of July | A night sky with fireworks, flag bunting and stripes. A sparkler for a baton. Dark. |
| Halloween | A harvest moon behind a haunted hill, with bats, jack-o'-lanterns, a cobweb and tombstone buttons. A bone for a baton. Dark. |
| Thanksgiving | A harvest table in cream and copper: pressed leaves, wheat, corn stalks and pumpkins. A turkey feather for a baton. Light. |
| Hanukkah | A deep blue night of stars and spinning dreidels, with a menorah and all nine flames lit. A candle with a flame for a baton. Dark. |
| Christmas | Evergreens in the snow, string lights and a dressed tree. A candy cane with a bow. Dark. |
| New Year's | Midnight over the city skyline, with fireworks, confetti and a mirror ball waiting to drop. A party wand for a baton. Dark. |

### Seasonal themes: Seasons

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/winter-metronome.png" width="24%" alt="Winter theme, with an icicle for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/spring-metronome.png" width="24%" alt="Spring theme, with a flower stem for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/summer-metronome.png" width="24%" alt="Summer theme, with a striped sun stick for a baton">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/autumn-metronome.png" width="24%" alt="Autumn theme, with a leafy twig for a baton">
</p>

| Theme | The look |
| --- | --- |
| Winter | A snow day: flakes, frosted pines, drifts and icicles. An icicle for a baton. Light. |
| Spring | Green hills, wild flowers, a blossom branch and a passing shower. A flower stem for a baton. Light. |
| Summer | Dusk by the sea: the sun going down, glitter on the water, palms and a sailboat. A striped sun stick. Dark. |
| Autumn | A low harvest moon, bare branches, hills and falling leaves. A leafy twig for a baton. Dark. |

The whole app is dressed, not only the backdrop: the strobe disc, the drone's chord figure and the widgets too.

<p>
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/christmas-intune.png" width="24%" alt="Strobe tuner in the Christmas theme, with baubles round the disc">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/halloween-drone.png" width="24%" alt="Drone in the Halloween theme">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/spring-intune.png" width="24%" alt="Strobe tuner in the Spring theme, with flowers round the disc">
  <img src="https://raw.githubusercontent.com/VicStinger/Tutti/screenshots/summer-widgets.png" width="24%" alt="Tune-up and tempo widgets in the Summer theme">
</p>

## Install it

The IPA is not signed with an Apple developer certificate, so you sign it yourself when you install it.

1. Download `Tutti.ipa` from the [latest release](https://github.com/VicStinger/Tutti/releases/latest).
2. Install it with [Sideloadly](https://sideloadly.io), [AltStore](https://altstore.io), [SideStore](https://sidestore.io) or [Baristore] (https://github.com/barismd/BariStore) using your Apple ID.
3. On the phone, turn on **Settings > Privacy & Security > Developer Mode**, and if asked, trust your Apple ID under **Settings > General > VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days until you refresh or reinstall it.

The widgets are an app extension inside the IPA. Leave app extensions switched on when you install it (in Sideloadly, don't tick "Remove app extensions"). On a free Apple ID the extension uses a second App ID, and free accounts only get a few, so if the install stops with an App ID message, remove an old sideloaded app or wait for the weekly limit to reset.

## Build it

Open `Tutti.xcodeproj` in Xcode 16 or later, choose your team under Signing, and run.

Every push to `main` also builds on GitHub Actions: it runs the tests, publishes the IPA to a release, then opens the app in a simulator and saves the pictures above to the `screenshots` branch. A push to a branch named `dev/...` does the same checks and takes the pictures (into `screenshots-dev`), but publishes nothing.

```
Core/        the score (editing, layout, playback, MIDI), pitch detection, the pitch report, metronome timing, speed builder, links, drone and conducting maths, palettes, the theme calendar and the app icon names
App/         the SwiftUI app and audio engine
WidgetViews/ what the widgets draw (the app also shows them in its screenshot demos)
Widgets/     the widget extension: settings, timelines and the bundle
CoreTests/   tests for Core (swift test)
```

## Privacy

Pitch is worked out on your device. No sound is recorded, and the app has no network code. The microphone is only open while the tuner is on screen. The pitch report keeps only how sharp or flat each note was, on your phone.

## Credits

Made by [VicStinger](https://github.com/VicStinger), built with Claude, an AI model from Anthropic. The same credit is at the bottom of Settings in the app, and lives in `App/Credits.swift`.

Music symbols are set in [Bravura](https://github.com/steinbergmedia/bravura) by Steinberg, under the SIL Open Font License ([copy](App/Fonts/Bravura-LICENSE.txt)).

## Coming soon
More themes
