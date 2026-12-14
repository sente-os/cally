#!/bin/bash
NAME=cally VERSION=0.1 REVISION=26
SUMMARY="Cally, a small calendar in Deskbar's tray"
DESCRIPTION="Today's day of the month in Deskbar's tray; a click shows the \
month and the events that come. Events are files in ~/calendar, and alert \
with the system's notifications."
CATEGORIES="productivity"
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run on Haiku from sente-os/packages, which has lib.sh: this folder is its
# packages/cally, and this repository its src/cally.
ocaml_libraries
opam exec -- dune build --profile release bin/cally.exe > "$WORK/build.log" 2>&1
APP=$STAGE$PREFIX/apps/Cally
mkdir -p "$(dirname "$APP")"
cp _build/default/bin/cally.exe "$APP"
chmod 755 "$APP"
rc -o "$WORK/Cally.rsrc" "$REPO/packages/$NAME/Cally.rdef" \
	"$REPO/packages/$NAME/Icon.rdef"
xres -o "$APP" "$WORK/Cally.rsrc"
mimeset -f "$APP"

# Its item in Deskbar's tray, an add-on Deskbar loads, which Cally adds as
# it starts; and the job that starts it, in the background, at login.
mkdir -p "$STAGE$PREFIX/data/Cally" "$STAGE$PREFIX/data/user_launch"
g++ -O2 -shared -fPIC -Wall -Werror "-DITEM_CLASS=CallyItem${VERSION//./_}_$REVISION" \
	-o "$STAGE$PREFIX/data/Cally/Deskbar item" \
	"$REPO/packages/$NAME/CallyDeskbar.cpp" -lbe > "$WORK/deskbar.log" 2>&1
cp "$REPO/packages/$NAME/cally.launch" "$STAGE$PREFIX/data/user_launch/cally"

MENU=$STAGE$PREFIX/data/deskbar/menu/Applications
mkdir -p "$MENU"
ln -s ../../../../apps/Cally "$MENU/Cally"
create_package lib:libcurl
