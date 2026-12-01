#!/usr/bin/env bash
set -eu
: "${SKY130HD:?Set SKY130HD to the directory with the SKY130HD LEFs and platform Tcl scripts}"
: "${LIBERTY:?Set LIBERTY to the SKY130HD Liberty file}"
cd "$(dirname "$0")"
if [ "$#" -eq 0 ]; then set -- baseline compressor; fi
for design in "$@"; do
  DESIGN="$design" openroad -no_init -threads 2 -exit run.tcl > "build/$design/route.log" 2>&1
  DESIGN="$design" openroad -no_init -threads 2 -exit pdn_check.tcl > "build/$design/pdn_check.log" 2>&1
done
