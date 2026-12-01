"""Fetch a reproducible open SKY130 HD platform into a user-supplied directory."""
import argparse
import hashlib
from pathlib import Path
from urllib.request import urlopen

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('destination', type=Path)
args = parser.parse_args()
args.destination.mkdir(parents=True, exist_ok=True)
revision = '58710a4b342a6f8b3e4b1a87b51def0e2121bcc6'
base = f'https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/{revision}/flow/platforms/'
files = {
    'sky130hd/lef/sky130_fd_sc_hd.tlef': 'sky130_fd_sc_hd.tlef',
    'sky130hd/lef/sky130_fd_sc_hd_merged.lef': 'sky130_fd_sc_hd_merged.lef',
    'sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib': 'sky130hd.lib',
    'sky130hd/cdl/sky130hd.cdl': 'sky130hd.cdl',
    'sky130hs/rcx_patterns.rules': 'rcx_patterns.rules',
    **{f'sky130hd/{name}': name for name in ('make_tracks.tcl', 'setRC.tcl', 'global_connect.tcl', 'pdn.tcl')},
}
expected = dict(line.strip().split('  ', 1)[::-1] for line in Path(__file__).with_name('platform.sha256').read_text().splitlines())
for src, dest in files.items():
    data = urlopen(base + src, timeout=90).read()
    if hashlib.sha256(data).hexdigest() != expected[dest]:
        raise ValueError(f'Platform checksum mismatch: {dest}')
    (args.destination / dest).write_bytes(data)
