#!/usr/bin/env bash
# Enable the FEOL rule group in the ORFS reference runset for a second check.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
design=${1:?Use baseline or compressor}
case "$design" in baseline|compressor) ;; *) exit 2 ;; esac
: "${ORFS_FLOW:?Path to OpenROAD-flow-scripts flow/}"
out="$here/build/$design"
source_deck="$ORFS_FLOW/platforms/sky130hd/drc/sky130hd_drc.py"
python - "$source_deck" "$out/drc_feol.py" <<'PY'
from pathlib import Path
import sys
source=Path(sys.argv[1]).read_text()
assert source.count("FEOL = False") == 1
Path(sys.argv[2]).write_text(source.replace("FEOL = False", "FEOL = True"))
PY
python "$ORFS_FLOW/util/klayout_drc.py" --deck "$out/drc_feol.py" \
  --in-gds "$out/pe_registered.gds" --report-file "$out/drc_feol.lyrdb" > "$out/drc_feol.log" 2>&1
python - "$out/drc_feol.lyrdb" <<'PY'
import klayout.rdb as rdb,sys
db=rdb.ReportDatabase("DRC")
db.load(sys.argv[1])
print(f"{db.num_items()} FEOL+BEOL+OFFGRID markers")
sys.exit(int(db.num_items()!=0))
PY
