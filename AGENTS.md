# AGENTS.md

Cally is in OCaml: a program for Haiku on guitype.

## Commands

```sh
make setup    # once
make test
make lint
```

They run on any system.

## Layout

```
events/   what an event is, when it alerts
agenda/   days and their events, drawn
month/    the month, to pick a day from
screens/  the popover: calendar.mlx the month, its events, the form of one and
          the settings; computer.ml all it reads of the computer and does to it;
          test/test_screens.mlx uses it with no display
bin/      the program: the calendar, on this computer
test/     tests
package/  its package's build, icons, file types and Deskbar item, in C++;
          sente-os/packages builds it, on Linux
```

## Rules

- An event is a file of type `application/x-vnd.sente-event` in
  `~/calendar/Personal`: its name is its title, its `Event:` attributes the
  rest, indexed. The list follows a change made anywhere, by any program.
- Cally runs from login, hidden until clicked. Each minute it shows the
  alerts that passed in the last 15, and writes `Event:Alerted` on the file so
  that none shows twice.
- Deskbar never unloads an add-on, and makes a tray item from the first it
  loaded that has the item's class: the class is named for the package's
  version and revision (`package/build.sh`).
- The program follows Haiku's Human Interface Guidelines, through guitype's
  components.
- A release is made by hand, *Release Cally* in its Actions, at the version
  `package/build.sh` names: semantic, `0.2.0`, and new. `CHANGES.md` has an
  entry for it, which is its notes: a sentence saying what the release is,
  then `### New`, `### Fixed` or `### Upgrading`. A change a user meets adds
  its line there in the same commit, under `## Unreleased` until the version
  is set.

## Trying it

From a script, start it with `GUI_TRACE=1` and `--hidden`, and open it with
`hey application/x-vnd.sente-cally gtry with
'frame=BRect(1206,1,1225,17)'`. An event made from a script has its times
written by a program of one's own: air/OS's `addattr -t time` writes now,
whatever it is given.
