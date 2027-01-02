# Oracle exact pour Vec3d.distance_to() (tests/unit/core/test_vec3d.gd).
# Génère vec3d_distance_oracle.tsv : paires de points binary64 finis et leur classification exacte.
# Arithmétique rationnelle (fractions.Fraction) : aucun arrondi dans l'oracle.
#
# Colonnes : ax ay az bx by bz overflow min_value
#   ax..bz    : motif binaire IEEE 754 64 bits, entier signé décimal (exact, sans parsing décimal)
#   overflow  : 1 si ||A − B|| exact > F, sinon 0
#   min_value : motif binaire du plus petit float64 >= max_i |a_i − b_i| exact (vide si overflow = 1)
#
# Usage (depuis la racine du dépôt) : python -I tests/fixtures/vec3d_distance_oracle.py
# Le fichier généré est versionné ; ce script le régénère à l'identique (seed fixe).

from fractions import Fraction
import math
import os
import random
import struct

F = (2 - 2 ** -52) * 2.0 ** 1023
FR = Fraction(F)
SEED = 20270102
COUNT = 150
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "vec3d_distance_oracle.tsv")


def bits(v):
    return struct.unpack("<q", struct.pack("<d", v))[0]


def next_up(v):
    bits = struct.unpack("<q", struct.pack("<d", v))[0]
    return struct.unpack("<d", struct.pack("<q", bits + 1))[0]


def random_coord(rng):
    k = rng.random()
    if k < 0.25:
        base = rng.choice([F, F - 2.0 ** 971, F - 2.0 ** 970, 2.0 ** 1023, 2.0 ** 1022, 2.0 ** 969])
        return rng.choice([1.0, -1.0]) * base
    if k < 0.45:
        return rng.uniform(-1, 1) * 2.0 ** rng.randint(960, 1023)
    if k < 0.6:
        return rng.uniform(-1, 1) * 2.0 ** rng.randint(-1074, -1000)
    if k < 0.7:
        return rng.choice([0.0, 2.0 ** -1074, -(2.0 ** -1074)])
    return rng.uniform(-1, 1) * 2.0 ** rng.randint(-50, 1023)


def classify(a, b):
    diffs = [Fraction(p) - Fraction(q) for p, q in zip(a, b)]
    if sum(d * d for d in diffs) > FR * FR:
        return 1, None
    mx = max(abs(d) for d in diffs)
    v = float(mx)  # arrondi correct de Fraction vers float
    if Fraction(v) < mx:
        v = next_up(v)
    return 0, v


def main():
    rng = random.Random(SEED)
    rows = []
    # Cas nommés (limites déterministes) en tête de table.
    named = [
        ((F, 0.0, 0.0), (-(2.0 ** 969), 0.0, 0.0)),
        ((F, 2.0 ** -1074, 0.0), (2.0 ** 969, 0.0, 0.0)),
        ((F, 0.0, 0.0), (-(2.0 ** -1074), 0.0, 0.0)),
        ((F, 0.0, 0.0), (0.0, 0.0, 0.0)),
        ((0.5 * F, 0.0, 0.0), (-0.5 * F, 0.0, 0.0)),
        ((1.0 + 2.0 ** -52, 0.0, 0.0), (-(2.0 ** -60), 0.0, 0.0)),
        ((F, F, 0.0), (0.0, 0.0, 0.0)),
    ]
    rows.extend(named)
    while len(rows) < COUNT:
        a = tuple(random_coord(rng) for _ in range(3))
        b = tuple(random_coord(rng) for _ in range(3))
        if any(math.isinf(c) or math.isnan(c) for c in a + b):
            continue
        rows.append((a, b))

    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("# ax\tay\taz\tbx\tby\tbz\toverflow\tmin_value (motifs binaires int64 des float64)\n")
        for a, b in rows:
            overflow, min_value = classify(a, b)
            cells = [str(bits(c)) for c in a + b] + [str(overflow), "" if min_value is None else str(bits(min_value))]
            fh.write("\t".join(cells) + "\n")
    print("écrit :", OUT, "(", len(rows), "lignes )")


if __name__ == "__main__":
    main()
