# Cally

A small calendar in Deskbar, for [Haiku](https://www.haiku-os.org) and [air/OS](https://airos.works).
Today's day in the tray, and your month a click away.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/cally/ci.yml?branch=main&label=ci)](https://github.com/sente-os/cally/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/cally?label=release)](https://github.com/sente-os/cally/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![Haiku and air/OS](https://img.shields.io/badge/for-Haiku%20%C2%B7%20air%2FOS-f2cb5c)

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/cally/screenshot-1.png" width="820" alt="Cally's month open under Deskbar, with the events to come"></p>

## Features

- **In Deskbar**: today's day is in the tray, and a click shows the month and what is coming.
- **Reminders**: an event alerts once, with the system's notifications.
- **Your files**: each event is a file in `~/calendar`, which Tracker lists and finds.

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/cally/screenshot-2.png" width="820" alt="A new event in Cally, written under the month"></p>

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

## Contributing

See [AGENTS.md](AGENTS.md).

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
