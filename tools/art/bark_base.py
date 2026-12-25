#!/usr/bin/env python3
"""Finishes the Bark Knight Captain's base (pass 784) and lays out its review picture.

The same steps as the Marsh Hag Matriarch's (hag_base.py): grey flecks and loose pixels cut, and both
views on one palette of their own colors. His greys run darker than hers, a halo outside his outline;
his heartwood is cream, not grey, and stays. The generator stood his far foot and his lance a pixel or
two over his near foot's line, so both are brought down to it.

Run from the repository's root: python3 tools/art/bark_base.py [--master] [--review OUT.png]
"""
from hag_base import ROOT, main

# Per view: (first column, column past the last, a plain row to repeat, how many times).
DROPS = {"east": [(86, 107, 183, 2), (110, 208, 150, 2)], "south-east": [(77, 107, 183, 1), (110, 208, 150, 2)]}


def stand(view, a):
    """Brings each column span in DROPS down by repeating one plain row of it."""
    for x0, x1, row, n in DROPS[view]:
        a[row + n:, x0:x1] = a[row:-n, x0:x1].copy()
        a[row:row + n, x0:x1] = a[row, x0:x1]
    return a


if __name__ == "__main__":
    main(ROOT / "art" / "pixellab" / "bosses" / "bark_captain" / "base", "bark_captain", "The Bark Knight Captain",
         greys=(26, 255), fix=stand)
