#!/bin/bash
NAME=cally VERSION=0.2.0 REVISION=1
SUMMARY="Cally, a small calendar in Deskbar's tray"
DESCRIPTION="Today's day of the month in Deskbar's tray; a click shows the \
month and the events that come. Events are files in ~/calendar, and alert \
with the system's notifications."
CATEGORIES="productivity"
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run from sente-os/packages, which has lib.sh: this folder is its
# packages/cally, and this repository its src/cally.
ocaml_program bin/cally.exe apps/Cally Cally.rdef Icon.rdef

# Its item in Deskbar's tray, an add-on Deskbar loads, which Cally adds as
# it starts; and the job that starts it, in the background, at login.
cxx_addon "data/Cally/Deskbar item" \
	"-DITEM_CLASS=CallyItem${VERSION//./_}_$REVISION" CallyDeskbar.cpp -lbe
mkdir -p "$STAGE$PREFIX/data/user_launch"
cp "$REPO/packages/$NAME/cally.launch" "$STAGE$PREFIX/data/user_launch/cally"

deskbar_menu Cally
create_package
