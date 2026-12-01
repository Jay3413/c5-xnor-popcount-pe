"""Bit-accurate 64-input BNN reference and deterministic verification vectors."""
import argparse
from itertools import chain
from pathlib import Path
from random import Random

WIDTH = 64
MASK = (1 << WIDTH) - 1
SEED = 378


def dot_product(x, w):
    """Bit 1 encodes +1 and bit 0 encodes -1."""
    dot = 0
    for bit in range(WIDTH):
        a = 2 * ((x >> bit) & 1) - 1
        b = 2 * ((w >> bit) & 1) - 1
        dot += a * b
    return dot


def layer(x, weights):
    """Inference mode: all channels use the same fixed example BN parameters."""
    return [int(3 * dot_product(x, w) - 6 >= 0) for w in weights]


def coverage_vectors(rng):
    for matches in range(WIDTH + 1):
        for _ in range(16):
            x = rng.getrandbits(WIDTH)
            same = sum(1 << i for i in rng.sample(range(WIDTH), matches))
            w = (~x & MASK) ^ same
            yield x, w, layer(x, [w])[0]


def random_vectors(rng):
    for _ in range(1024):
        x, w = rng.getrandbits(WIDTH), rng.getrandbits(WIDTH)
        yield x, w, layer(x, [w])[0]


def layer_vectors(rng):
    weights = [rng.getrandbits(WIDTH) for _ in range(8)]
    for _ in range(128):
        x = rng.getrandbits(WIDTH)
        for w, expected in zip(weights, layer(x, weights)):
            yield x, w, expected


def write_vectors(path):
    rng = Random(SEED)
    counts = set()
    tested = 0
    with path.open("w", encoding="ascii") as out:
        for x, w, expected in chain(coverage_vectors(rng), random_vectors(rng),
                                    layer_vectors(rng)):
            p = WIDTH - (x ^ w).bit_count()
            if expected != (p >= 33):
                raise AssertionError(f"Fold mismatch for {x:016x}, {w:016x}")
            out.write(f"{x:016x} {w:016x} {expected}\n")
            counts.add(p)
            tested += 1
    if counts != set(range(WIDTH + 1)):
        raise AssertionError("Incomplete popcount coverage")
    print(f"Python reference passed: {tested} vectors, {len(counts)}/65 counts; "
          "includes 128 layer inputs x 8 output channels.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vectors", type=Path)
    write_vectors(parser.parse_args().vectors)
