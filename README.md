# Cally

**A Deskbar calendar for [Haiku](https://www.haiku-os.org).**

Cally keeps today's date in sight, in Deskbar. Click it to see the month and
what is coming up. Add an event right there, choose when to be reminded, and a
notification tells you in time.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/cally/ci.yml?branch=main&label=ci)](https://github.com/sente-os/cally/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/cally?label=release)](https://github.com/sente-os/cally/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![For Haiku](https://img.shields.io/badge/for-Haiku-f2cb5c)

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/cally/screenshot-1.png" width="820" alt="Cally open under Deskbar: the month, and the events of the days ahead"></p>

## Features

- **Always in sight**: today's date is in Deskbar, and a click shows the month and the days ahead.
- **New events in place**: write one right under the month, with a time or for the whole day.
- **Reminders in time**: when an event starts, or up to a day before, as a notification.
- **Your week, your way**: choose the day it starts on, how times are shown, and how long a new event lasts.
- **Yours to keep**: your events stay on your computer, in the `calendar` folder of your home.

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/cally/screenshot-2.png" width="820" alt="A new event in Cally, with its title, time and reminder"></p>

## Install

On Haiku, 64-bit Intel or AMD:

```sh
pkgman add-repo https://pkg.getsente.io/haiku/x86_64
pkgman install cally
```

On [air/OS](https://airos.works), 64-bit ARM:

```sh
pkgman add-repo https://pkg.getsente.io/airos/arm64
pkgman install cally
```

## Contributing

See [AGENTS.md](AGENTS.md).

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
