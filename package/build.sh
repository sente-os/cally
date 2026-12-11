#!/bin/bash
NAME=sente_calendar VERSION=0.1 REVISION=22
SUMMARY="Calendar, the month from the day in Deskbar's tray"
DESCRIPTION="Today's day of the month in Deskbar's tray; a click shows the \
month and the events that come. Events are files in ~/calendar, and alert \
with the system's notifications."
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run on Haiku from sente-os/packages, which has lib.sh: this folder is its
# packages/sente_calendar, and this repository its src/sente_calendar:
# HaikuPorts has another calendar.
ocaml_libraries
opam exec -- dune build --profile release bin/calendar.exe > "$WORK/build.log" 2>&1
APP=$STAGE$PREFIX/apps/Calendar
mkdir -p "$(dirname "$APP")"
cp _build/default/bin/calendar.exe "$APP"
chmod 755 "$APP"
rc -o "$WORK/Calendar.rsrc" "$REPO/packages/$NAME/Calendar.rdef" \
	"$REPO/packages/$NAME/Icon.rdef"
xres -o "$APP" "$WORK/Calendar.rsrc"
mimeset -f "$APP"

# Its item in Deskbar's tray, an add-on Deskbar loads, which Calendar adds as
# it starts; and the job that starts it, in the background, at login.
mkdir -p "$STAGE$PREFIX/data/Calendar" "$STAGE$PREFIX/data/user_launch"
g++ -O2 -shared -fPIC -Wall -Werror "-DITEM_CLASS=CalendarItem${VERSION//./_}_$REVISION" \
	-o "$STAGE$PREFIX/data/Calendar/Deskbar item" \
	"$REPO/packages/$NAME/CalendarDeskbar.cpp" -lbe > "$WORK/deskbar.log" 2>&1
cp "$REPO/packages/$NAME/calendar.launch" "$STAGE$PREFIX/data/user_launch/calendar"

MENU=$STAGE$PREFIX/data/deskbar/menu/Applications
mkdir -p "$MENU"
ln -s ../../../../apps/Calendar "$MENU/Calendar"
create_package lib:libcurl
