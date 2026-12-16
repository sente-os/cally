# Cally

A small calendar for [Haiku](https://www.haiku-os.org) and
[air/OS](https://airos.works).

![Cally on the desktop](https://raw.githubusercontent.com/sente-os/packages/main/registry/cally/screenshot-1.png)

Today's day is in Deskbar's tray. A click shows the month and the events that
come, and an event alerts with the system's notifications. Each event is a file
in `~/calendar`, which Tracker lists and finds.

## Install

On Haiku, 64-bit Intel or AMD:

```sh
pkgman add-repo https://pkg.getsente.io/haiku/x86_64
pkgman install cally
```

On air/OS, 64-bit ARM:

```sh
pkgman add-repo https://pkg.getsente.io/airos/arm64
pkgman install cally
```
