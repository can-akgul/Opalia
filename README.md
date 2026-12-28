# Opalia

<img src="ios/Opalia/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" alt="Opalia app icon">

A space-themed, privacy-first visual mood diary. Pour the colours of your day from potion bottles into a glass orb, stir them with your finger and keep the result. iPhone, iOS 17+, Swift / SwiftUI / Metal. (Opalia is a working title.)

## Screens

### Today
The day starts calm: the week on top and an empty orb in the middle. Tap the orb or Add to bring up the potion shelf, or open the daily reminder to land there directly. The shelf has two rows, feelings that lift you above and heavier ones below. Each row slides on its own; the bottles sway and the liquid sloshes as it goes. Press and hold a bottle to pour, stir with your finger, save. The orb flies to its place in the week strip.

Stroking the glass hums softly, with a liquid wash and a light rumble that follow the speed of the finger. The saved orb lands in the week strip with a tick, and drops into the dome from the top the next time it is opened.

| Stirred | Dropped into the dome |
|---|---|
| ![](docs/screenshots/23-stirred.jpg) | ![](docs/screenshots/24-dome-arrival.jpg) |

| Empty day | Shelf open | Shelf sliding | Pouring | Saved |
|---|---|---|---|---|
| ![](docs/screenshots/01-today-empty.jpg) | ![](docs/screenshots/22-pour-shelf.jpg) | ![](docs/screenshots/45-shelf-sliding.jpg) | ![](docs/screenshots/02-pouring.jpg) | ![](docs/screenshots/03-today-saved.jpg) |

### First launch
Two questions, name and age, both optional and never sent anywhere. Then the first orb is filled together on the real pour screen: a finger shows the gesture and each lesson ends when you have done it yourself. No account, no slides.

| Name | Age | First pour | Stirring |
|---|---|---|---|
| ![](docs/screenshots/37-welcome-name.jpg) | ![](docs/screenshots/38-welcome-age.jpg) | ![](docs/screenshots/40-guide-pour.jpg) | ![](docs/screenshots/42-guide-stir.jpg) |

### Day panel
Tapping the orb opens it read-only. The pencil unlocks the note, texture, music and photo. Past days have no pencil.

| Today, read-only | Editing | Past day |
|---|---|---|
| ![](docs/screenshots/04-day-panel.jpg) | ![](docs/screenshots/05-day-editing.jpg) | ![](docs/screenshots/18-past-day.jpg) |

### Library: Calendar
When the month changes, the page curls up and over the rings.

| Month | Page turning | Orb of the Month | Share card |
|---|---|---|---|
| ![](docs/screenshots/06-calendar.jpg) | ![](docs/screenshots/07-calendar-flip.jpg) | ![](docs/screenshots/08-month-summary.jpg) | ![](docs/screenshots/09-share-card.jpg) |

### Recap and sharing
When a month or a year ends, its orb is ready on the Today screen. It opens a share studio with four outputs, all made on the phone: a 9:16 story card, a wallpaper in the phone's own size with room for the clock, a 2400 × 3600 poster with every orb of the period, and a short looping 1080 × 1920 video of the orbs dropping into the dome. Notes and photos are never included.

| Offer | Orb of the Year | Wallpaper | Poster | Video |
|---|---|---|---|---|
| ![](docs/screenshots/28-recap-offer.jpg) | ![](docs/screenshots/29-year-orb.jpg) | ![](docs/screenshots/30-wallpaper-year.jpg) | ![](docs/screenshots/31-poster-year.jpg) | ![](docs/screenshots/32-video-year.jpg) |

### Library: Dome
Every orb in a glass dome, with physics. Shake it, zoom in, line the orbs up as a constellation, or turn it a full 360° with a finger.

Tap an orb and the camera flies to it: the jar turns to bring it forward, the orbs in the way fade and the orb is drawn live. The arrows walk to the previous and next day, and a second tap opens the day.

| Year | Month | Constellation |
|---|---|---|
| ![](docs/screenshots/10-dome.jpg) | ![](docs/screenshots/20-dome-month.jpg) | ![](docs/screenshots/11-constellation.jpg) |

| Close to a day | Previous day | Among the stars |
|---|---|---|
| ![](docs/screenshots/25-dome-close.jpg) | ![](docs/screenshots/26-dome-previous-day.jpg) | ![](docs/screenshots/27-constellation-close.jpg) |

### Library: Potions
12 built-in emotions, 5 palettes and your own potions. Orbs stay tied to their potions: change a potion's colour or name, or switch the palette, and every past orb, summary and the dome follow. The pattern stays the same.

| Shelf | Palettes | New potion |
|---|---|---|
| ![](docs/screenshots/12-potions.jpg) | ![](docs/screenshots/19-palettes.jpg) | ![](docs/screenshots/13-potion-editor.jpg) |

### Profile and pairing
Streak, unlocked textures, pairing and settings.

| Profile | Settings | Veiled partner orb |
|---|---|---|
| ![](docs/screenshots/14-profile.jpg) | ![](docs/screenshots/15-settings.jpg) | ![](docs/screenshots/16-partner-veiled.jpg) |

### Widgets
Orb of the Day, Orb of the Week, Orbs of the Month (a small calendar) and Orb for Two. All come in small; the week and the pair also in medium. The app draws the orbs and leaves only their pictures in the shared App Group folder, so notes, photos and emotion names never reach a widget. Day, week and month empty themselves at midnight. A tap opens the matching screen.

| On the Home Screen |
|---|
| ![](docs/screenshots/48-widgets-home.jpg) |

### Languages
Turkish on Turkish phones, English everywhere else.

| Calendar | Dome | Palettes | Day panel |
|---|---|---|---|
| ![](docs/screenshots/en-calendar.jpg) | ![](docs/screenshots/en-dome-month.jpg) | ![](docs/screenshots/en-palettes.jpg) | ![](docs/screenshots/en-day-panel.jpg) |

The streak, orbs and partner in these screenshots are sample data. A normal launch starts empty, and entries stay on that phone. Screenshots are taken by the `ios/OpaliaUITests` tour on an iPhone 16 Pro simulator in GitHub Actions.

## Structure

```
ios/
  Packages/OpaliaCore   Business rules: colour field, pouring, journal, streaks, dome physics. No UI, also tested on Linux.
  OpaliaWidgets         Home Screen widgets; they only show pictures the app has drawn
  Shared                Code and strings used by both the app and the widgets
  Opalia/App            Launch, tabs and AppDependencies, the single place where dependencies are wired
  Opalia/Features       Today, Day, Library, Summary, Profile, Widgets
  Opalia/Domain         JournalStore: the single source of truth for the archive and preferences
  Opalia/Services       Storage, sound, haptics, motion, reminders, pairing; all behind protocols
  Opalia/Rendering      Metal: orb, bottles, shelf, dome and the curling page
  Opalia/Design         Shared visual components
  OpaliaTests           Unit tests of the view models, storage and rendering, with fakes, spies and mocks in Doubles/
  OpaliaUITests         Screen tour
docs/brand/icon.svg     Vector source of the app icon
prototype/              The approved HTML design prototype
```

## Running

- **App:** open `ios/Opalia.xcodeproj` in Xcode 16+. To run on a phone, select your own team.
- **Core tests** (macOS or Linux): `cd ios/Packages/OpaliaCore && swift test`
- **App tests:** Cmd+U in Xcode
- **Translations:** Turkish strings live in the code, English ones in `ios/Scripts/english.json`. After adding a string, run `python3 ios/Scripts/strings.py`; it reports missing translations.
- **Sample data:** launch options `-demo`, `-demoToday`, `-demoPairing poured`, `-empty`. Sample data is never written to disk.
- **Prototype:** `python3 -m http.server -d prototype 8123`

## Pipelines

| Workflow | When | What |
|---|---|---|
| `tests.yml` | every pull request and push to main, Linux | core tests with at least 95% coverage, translations, SwiftLint, workflow lint, secret scan |
| `app-tests.yml` | pull request pushes that touch the app, macOS | app unit tests and their coverage |
| `ios.yml` | when a pull request opens, or by hand, macOS | Release build and the screen tour with screenshots; a run by hand can take a few test classes, so parts go side by side |
| `release.yml` | tag `v1.2.0`, or by hand, macOS | tests, then archive, sign and upload to TestFlight |

`release.yml` needs the App Store Connect API secrets listed at the top of the file. It has not run yet: there is no developer account so far.

## Not there yet

- Pairing backend and iCloud backup. Both need an Apple Developer account.
- The widget for two says so until pairing works.

## Documents (Turkish)

- [Product and screen architecture](docs/REFERENCE.md)
- [Decisions](docs/DECISIONS.md)
