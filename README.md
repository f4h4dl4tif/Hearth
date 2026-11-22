# Hearth

A cozy, local-first personal dashboard for macOS. To-dos, journaling, habits, a focus timer and a shelf of what you're enjoying, all in one warm window. No account, no cloud, no subscription, no AI noise.

## Build & run

```bash
./build.sh            # builds build/Hearth.app (Apple Silicon, macOS 14+, needs Xcode installed)
open build/Hearth.app
./make_dmg.sh          # builds build/Hearth-1.0-AppleSilicon.dmg (drag-to-Applications installer)
```

## Features

- **Home:** time-of-day greeting, a daily quote (click ↻ for another), a countdown banner in the final week before an event, **Today's Top 3** chips, and rearrangeable cards: Currently Enjoying, On Your Plate, Habits, Notes, Countdowns, Quick Links, Photo, Focus.
- **Consuming:** books, shows, movies, games, audiobooks and podcasts. Status (enjoying / up next / paused / finished), ratings, progress, notes, cover photos with a **pan-and-zoom cropper**, generated covers when there's no photo, and **Share as card** (copy, save PNG or the share sheet).
- **Checking In:** journal entries with rotating prompts, a mood check, a font, ink and paper colour per entry, photos (pick or drop), search and word count. No streaks.
- **Working:** custom task lists with colours, Starred and Upcoming views, due dates, notes, drag to reorder, move between lists. Also a **Pomodoro** timer (focus, short and long breaks, auto-start, sound and notification, today's log) and **habits** with a 7-day grid, resting/archiving and reordering.
- **Notes:** rich text with bold, italic, strikethrough and bulleted or numbered lists (⌘B, ⌘I, ⇧⌘X, ⇧⌘8, ⇧⌘7). Lists continue when you press Return.
- **Personalising:** 22 palettes (11 everyday and 11 seasonal or holiday), each with a light and a dark variant. A **custom palette** builder, 10 fonts, light, dark or system mode, card visibility and order, and your own quotes.
- **Your data:** a single file at `~/Library/Application Support/Hearth/dashboard-data.json`, with photos in `images/` next to it. Settings has Show in Finder, Export backup, Import backup (it keeps a copy of the current file first) and Erase everything.

Shortcuts: ⌘1–4 switch pages, ⌘, opens Settings, ⇧⌘F opens the focus timer, ⇧⌘P starts or pauses focus, ⇧⌘D toggles light and dark, and ⌘N adds a journal entry (on Checking In).

## Testing without touching your data

```bash
HEARTH_DATA_DIR=/tmp/hearth-test HEARTH_DEMO=1 build/Hearth.app/Contents/MacOS/Hearth
```
Optional: `HEARTH_PAGE=working|journal|consuming|settings`, `HEARTH_PALETTE=rose`, `HEARTH_APPEARANCE=dark`, `HEARTH_SNAPSHOT=/path.png` (saves the window as a PNG and quits).
