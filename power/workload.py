"""1024 cyclic transactions. Eight weights evaluate each of 128 layer inputs."""
from pathlib import Path
from random import Random
import sys

rng = Random(378)
weights = [rng.getrandbits(64) for _ in range(8)]
with Path(sys.argv[1]).open("w") as output:
    for _ in range(128):
        x = rng.getrandbits(64)
        for w in weights:
            dot = sum(1 if (x >> i & 1) == (w >> i & 1) else -1 for i in range(64))
            y = int(3 * dot - 6 >= 0)
            print(f"{y:x}{x:016x}{w:016x}", file=output)
