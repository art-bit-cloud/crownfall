#!/bin/sh
# tools/sheet.sh part first count step crop columns out width
powershell -NoProfile -ExecutionPolicy Bypass -File tools/sheet.ps1 -Part $1 -First $2 -Count $3 -Step $4 -Crop $5 -Columns $6 -Width $8 -Out "$(cygpath -w "$PWD/build/captures/$7.jpg")"
