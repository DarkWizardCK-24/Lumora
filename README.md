<p align="center">
  <img src="assets/branding/logo.png" alt="Lumora logo" width="120" />
</p>

<h1 align="center">Lumora</h1>
<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white" />
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-003B57?logo=sqlite&logoColor=white" />
  <img alt="Windows" src="https://img.shields.io/badge/Windows-0078D4?logo=windows&logoColor=white" />
  <img alt="Android" src="https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white" />
</p>
<p align="center"><b>A calendar-first learning planner</b><br/>
Set a target, book your learning on the calendar, tick it off, and watch each day turn green.</p>

<p align="center">
  <img src="docs/thumbnails/lumora-thumb-2-devices.png" alt="Lumora on desktop and phone" width="90%" />
</p>

---

## About

Lumora answers three everyday questions for anyone learning something big (a language, Python, DSA, an exam):

*What should I learn today? Did I actually do it? Am I on track for my deadline?*

Everything lives **on your device**, encrypted behind your account. There is no cloud, no sign-up with a server and nothing needs the internet.

## How it works

1. **Set a target** — what you want to learn and by when (for example "Finish Python basics by 30 Nov").
2. **Book learning** — pick a day on the calendar, say what you will learn, for how long, and optionally repeat it (every day, weekdays, weekly).
3. **Do it and tick it off** — start the study timer or just tick the booking. The calendar colours the day for you.
4. **Break big steps down** — add milestones to a target. Give each a checklist, and attach the programs, files and notes you wrote while practising.

## Screenshots

### Desktop

| Today | Calendar |
|---|---|
| ![Today](docs/screenshots/desktop-today.png) | ![Calendar](docs/screenshots/desktop-calendar.png) |

| Targets | Notes |
|---|---|
| ![Targets](docs/screenshots/desktop-targets.png) | ![Notes](docs/screenshots/desktop-notes.png) |

| Study timer | Progress |
|---|---|
| ![Study timer](docs/screenshots/desktop-study-timer.png) | ![Progress](docs/screenshots/desktop-progress.png) |

### Mobile

<p align="center">
  <img src="docs/screenshots/mobile-today.png" width="19%" />
  <img src="docs/screenshots/mobile-calendar.png" width="19%" />
  <img src="docs/screenshots/mobile-targets.png" width="19%" />
  <img src="docs/screenshots/mobile-notes.png" width="19%" />
  <img src="docs/screenshots/mobile-more.png" width="19%" />
</p>

## Features

The menu has five items: **Today, Calendar, Targets, Notes, Settings**. Everything else sits one tap away under "More tools".

| Area | What you get |
|---|---|
| **Today** | A greeting with a progress ring for your daily goal, four colour-coded cards (today's minutes, this week's hours, streak, active targets) that open the calendar or targets, today's bookings with tick boxes, and your targets with progress. |
| **Calendar** | One month grid. Each day is coloured: **green** all done, **amber** partly done, **red** missed, **indigo** booked, **blue** studied. A bar under each day shows every target that is running, from the day you added it to its due date, with a flag on the due date. Tap a day to book, tick off, set a target, write a note and see the targets running that day. |
| **Book a learning** | What, when, how long, which target, and an optional repeat (every day for a week, weekdays for 4 weeks, weekly for 8 weeks). Move to tomorrow, skip, edit or delete. |
| **Targets** | What you want to learn and a finish date, with a forecast of whether you are on track. Each target has its own checklist and attachments, and its milestones. |
| **Milestones** | Checkpoints inside a target. Each one has a **checklist** with a progress bar, plus **programs, files and notes** attached to it. A new milestone opens straight away so you can fill it in. |
| **Checklists** | On every milestone, target and calendar day. Type a step and press Enter; tick it off; swipe to delete. |
| **Attachments and logs** | Attach files (up to 8 MB each), write or paste a program, or link a note. Preview code with syntax colours, save a copy back out. Also available per calendar day for logs and data. Stored inside the encrypted database. |
| **Day notes** | A free-text note per calendar day that saves as you type and also appears in the Notes tab. |
| **Notes** | Markdown-style notes with autosave, favourites, archive, tags and instant search. |
| **Study timer** | Start, pause, resume and stop. Sessions survive restarts. Add past sessions by hand. A distraction-free Focus mode with Pomodoro blocks. |
| **Coding practice** | Log problems with platform, difficulty, result, time, approach and code, with a revision queue. |
| **Flashcards** | Spaced repetition (SM-2) decks, fully offline. |
| **Progress** | Hours per day, planned vs actual, streaks, and a weekly review. |
| **Account** | Email and password, a one-time recovery key, a short lock-out after repeated wrong passwords, and per-account encrypted data. |

## Design

**Typography** — [Manrope](https://fonts.google.com/specimen/Manrope) in weights 400, 500, 600 and 700.

**Colour** — indigo and royal blue, with soft shadows and rounded cards. KPI cards use a different hue each so they are easy to tell apart.

| Token | Colour | Hex |
|---|---|---|
| Indigo (brand) | ![](https://img.shields.io/badge/-%20%20%20%20-4F46E5) | `#4F46E5` |
| Royal blue | ![](https://img.shields.io/badge/-%20%20%20%20-4169E1) | `#4169E1` |
| Background | ![](https://img.shields.io/badge/-%20%20%20%20-F4F6FF) | `#F4F6FF` |
| Ink | ![](https://img.shields.io/badge/-%20%20%20%20-111A3E) | `#111A3E` |
| Done | ![](https://img.shields.io/badge/-%20%20%20%20-059669) | `#059669` |
| Partly done | ![](https://img.shields.io/badge/-%20%20%20%20-F59E0B) | `#F59E0B` |
| Missed | ![](https://img.shields.io/badge/-%20%20%20%20-DC2626) | `#DC2626` |

**Interaction** — numbers count up, cards lift on hover and press, sections slide in, and pages fade between tabs.

## Run and build

```bash
flutter pub get
flutter run -d windows          # or: flutter run -d <android device>
flutter build windows --release # output: build/windows/x64/runner/Release/
flutter test
```

Ship the whole `Release` folder, not just `lumora.exe`.

## Regenerating the screenshots

```bash
flutter build windows --debug
powershell -File tool/capture_screenshots.ps1   # builds a demo database and captures every page
python tool/make_thumbnails.py                  # promo images in docs/thumbnails (needs Pillow)
```

The capture script briefly takes over the screen while it opens each page.

## Project docs

[SIMPLE_GUIDE.md](SIMPLE_GUIDE.md) (plain-language tour) · [ARCHITECTURE.md](ARCHITECTURE.md) · [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md) · [RESPONSIVE_DESIGN.md](RESPONSIVE_DESIGN.md) · [TESTING.md](TESTING.md)

## License

All rights reserved. See [LICENSE](LICENSE).
