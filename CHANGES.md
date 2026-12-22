# Changes

## 0.2.4 (2026-12-22)

Its package links to its source.

### Changed

- The package names its repository on GitHub as its homepage first, which
  HaikuDepot links to, and getsente.io second.

## 0.2.3 (2026-12-21)

About names the version that is installed.

### Fixed

- About shows the version that is installed: it showed the one before.

## 0.2.2 (2026-12-21)

The day in Deskbar changes with Deskbar's clock.

### Fixed

- The day in Deskbar changes together with Deskbar's clock, at midnight and when
  the clock is set: it could be 20 seconds behind.
- Cally's item stays in Deskbar when an update replaces it.
- Text stands in the middle of its buttons and fields, whatever its font.
- Cally says so and stops when the system names no folder for its settings, and
  no longer goes on without one.

## 0.2.1 (2026-12-19)

Events keep their days and their length, and what is being written is kept.

### Fixed

- An event left open keeps its day: saved on a later one, it moved to that day.
- An event of several days, as another program can make, keeps them when it is
  changed, and Cally says when it ends.
- An event that could not be saved, as on a full disk, can be saved again: a
  new one left an empty file, and a renamed one was no longer found.
- What is being written stays when an alert or an event's file is opened, or
  the settings: they come once it is saved or cancelled.
- Left open over midnight, Cally turns to the new day.
- An alert is shown once even where its event's file cannot be changed.

## 0.2.0 (2026-12-16)

A new icon, and one library fewer to install.

### New

- A new icon, drawn to Haiku's guidelines: it stands on the same floor as the
  system's own.
- Cally needs no libcurl.

## 0.1-26 (2026-12-13)

First public release.

### New

- Today's day in Deskbar's tray, and a click on it shows the month and the
  events to come.
- An event alerts with the system's notifications, once.
- Each event is a file in `~/calendar`, which Tracker lists and finds.
