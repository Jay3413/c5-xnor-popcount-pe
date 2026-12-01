#!/usr/bin/env bash
# Run for one variant after physical/route.sh completes.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
variant=${1:?Use baseline or compressor}
case "$variant" in baseline|compressor) ;; *) exit 2 ;; esac
: "${ORFS_FLOW:?Path to the ORFS flow directory with util and platforms/sky130hd}"
: "${SKY130HD:?Path to the technology LEF and standard-cell LEF}"
tech="$ORFS_FLOW/platforms/sky130hd"
out="$here/build/$variant"
routed="$here/../physical/build/$variant"
mkdir -p "$out"
python - "$tech/sky130hd.lyt" "$out/sky130hd.lyt" "$SKY130HD" <<'PY'
import pathlib,sys,xml.etree.ElementTree as ET
source,dest,base=map(pathlib.Path,sys.argv[1:])
tree=ET.parse(source)
cfg=tree.getroot().find("reader-options/lefdef")
for el in cfg.findall("lef-files"): cfg.remove(el)
for name in ["sky130_fd_sc_hd.tlef","sky130_fd_sc_hd_merged.lef"]:
    path=(base/name).resolve(strict=True)
    ET.SubElement(cfg,"lef-files").text=str(path)
tree.write(dest,encoding="utf-8")
PY
python "$ORFS_FLOW/util/def2stream.py" --design-name pe_registered \
  --in-def "$routed/routed.def" --in-files "$tech/gds/sky130_fd_sc_hd.gds" \
  --out-file "$out/pe_registered.gds" --tech-file "$out/sky130hd.lyt" > "$out/stream.log" 2>&1
python "$ORFS_FLOW/util/klayout_drc.py" --deck "$tech/drc/sky130hd_drc.py" \
  --in-gds "$out/pe_registered.gds" --report-file "$out/drc.lyrdb" > "$out/drc.log" 2>&1
ORFS_CELL_CDL="$tech/cdl/sky130hd.cdl" C5_ODB="$routed/routed.odb" C5_CDL="$out/top.cdl" \
  openroad -no_init -exit "$here/write_cdl.tcl" > "$out/cdl.log" 2>&1
cat "$out/top.cdl" "$tech/cdl/sky130hd.cdl" > "$out/full.cdl"
python "$ORFS_FLOW/util/klayout_lvs.py" --deck "$tech/lvs/sky130hd_lvs.py" \
  --in-gds "$out/pe_registered.gds" --top-cell pe_registered \
  --cdl-file "$out/full.cdl" --report-file "$out/lvs.lvsdb" > "$out/lvs.log" 2>&1
python - "$out" <<'PY'
import sys,pathlib
import klayout.rdb as rdb
out=pathlib.Path(sys.argv[1])
r=rdb.ReportDatabase("DRC")
r.load(str(out/"drc.lyrdb"))
items=r.num_items()
lvs="Congratulations! Netlists match." in (out/"lvs.log").read_text()
print(f"{out.name}: {items} DRC markers, LVS match={lvs}")
sys.exit(int(items != 0 or not lvs))
PY
