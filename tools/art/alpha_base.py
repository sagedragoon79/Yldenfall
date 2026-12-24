#!/usr/bin/env python3
"""Finishes the Clockwork Alpha's base (pass 785) and lays out its review picture.

The Marsh Hag Matriarch's steps (hag_base.py), with two differences. His legs, neck and tail are steel,
so the pass that cuts grey flecks is off: it would eat them. And the generator stood his near front paw
a pixel under the other three, so those three come down to it.

Run from the repository's root: python3 tools/art/alpha_base.py [--master] [--review OUT.png]
"""
from hag_base import ROOT, main

# Per view: the columns of the legs to bring down, and a plain row of their shins to repeat.
LEGS = {"east": ([(0, 105), (144, 208)], 166), "south-east": ([(0, 92), (126, 208)], 162)}


def level(view, a):
    """Stands every paw on the near front paw's line."""
    spans, row = LEGS[view]
    for x0, x1 in spans:
        a[row + 1:, x0:x1] = a[row:-1, x0:x1].copy()
    return a


if __name__ == "__main__":
    main(ROOT / "art" / "pixellab" / "bosses" / "clockwork_alpha" / "base", "clockwork_alpha",
         "The Clockwork Alpha", greys=(256, 256), fix=level)
