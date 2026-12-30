#!/usr/bin/env python3
"""Asks PixelLab for the shop's pictures (design bible 12.265): its keepers, its wares, its counter and
the carved frame every menu wears. `shop_pictures.py` packs what is kept.

Usage: python3 tools/art/shop_paint.py --keepers ID [ID...]   a bust from each one's own sprite
       python3 tools/art/shop_paint.py --wares ID [ID...]     5 generations each
       python3 tools/art/shop_paint.py --scenes NAME [NAME...]  over a blockout, 25 generations each
       python3 tools/art/shop_paint.py --sheet OUT.png        draw the blockouts, spend nothing
The first three can be given together. Takes land in art/pixellab/shop/<kind>/<id>/.
"""
import base64
import io
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PEOPLE = ROOT / "art" / "pixellab" / "people"


def b64(im):
    png = io.BytesIO()
    im.save(png, "PNG")
    return base64.b64encode(png.getvalue()).decode()


def post(endpoint, body, out, note):
    f = Path(tempfile.mkdtemp()) / "request.json"
    f.write_text(json.dumps(body))
    return subprocess.run([sys.executable, str(HERE / "pixellab.py"), "post", endpoint, str(f), out, note]).returncode == 0


def keeper(npc_id):
    im = Image.open(PEOPLE / npc_id / "f00.png").convert("RGBA")
    im = im.crop(im.getbbox())
    side = max(im.size) + 8
    square = Image.new("RGBA", (side, side))
    square.paste(im, ((side - im.width) // 2, side - im.height - 4))
    body = {"direction": "character_to_portrait", "image": {"type": "base64", "base64": b64(square), "format": "png"}, "view": "side", "result_size": 128}
    return post("portrait-character-pro", body, f"shop/keepers/{npc_id}", f"{npc_id}: a shopkeeper's bust from their own sprite. Subscription generations")


# What each ware is, in physical words. One picture serves every chart. Dyes have none: their shelf leaves no counter.
WARES = {
    "long_sword": "one plain steel longsword with a straight brass crossguard, a brown leather grip and a round brass pommel, the blade pointing up to the right",
    "leather_armor": "one sleeveless brown tanned leather jerkin, laced up the front, with a wide belt and stitched seams, empty, as if worn by an invisible man",
    "small_shield": "one small round wooden buckler with an iron rim and a domed iron boss in its middle, seen from the front",
    "dwarvish_broad_sword": "one huge broad dwarven greatsword of dark blue-grey iron with angular knotwork along the blade, a square red-lacquered crossguard and a long two-handed grip, the blade pointing up to the right",
    "copper_key": "one large ornate old copper key, reddish orange metal with a little green patina, a round bow and two teeth",
    "silver_key": "one large ornate old silver key, cold pale grey metal, a shield-shaped bow with red lacquer in it and three teeth",
    "gold_key": "one large ornate old gold key, warm yellow metal, a crown-shaped bow and three teeth",
    "thorn_key": "one large key made of a twisted dark green bramble stem with red thorns, its bow a ring of thorny vine, its teeth pale silver",
    "mana_dew": "one large glowing blue dewdrop lying in a cupped green leaf",
    "life_fruit": "one round ripe red fruit with a golden sheen, a short twig and two green leaves",
    "ointment": "one squat round wooden jar of thick green balm, its bark lid leaning against it, a strip of linen tied round the jar",
    "amber_band": "one finger ring of old gold set with a large round piece of honey-colored amber",
    "tonic": "one round-bellied glass bottle of murky green tonic with a cork and a sprig of bitter leaves tied to its neck",
    "elixir": "one tall faceted glass bottle of glowing golden amber liquid with a carved wooden stopper sealed in wax",
    "hawthorn_spikes": "one bundle of six long dark sharpened wooden thorns tied together with red cord",
    "riveted_coat": "one sleeved coat of thick tan leather covered in rows of round iron rivets, with iron shoulder plates and a wide belt, empty, as if worn by an invisible man",
    "large_shield": "one tall kite shield, red-painted wood with an iron rim, iron bands and a pale painted tree on it, seen from the front",
    "whetstone_ring": "one heavy finger ring cut from rough grey whetstone with a thin steel edge band",
    "temper_1": "one dark iron anvil with a glowing orange sword blade lying across it and a hammer leaning on its foot",
    "temper_2": "one dark iron anvil with a glowing white-hot sword blade lying across it and a jagged shard of pink glass on the blade",
    "stride_knot": "one thick cord of plaited cream and green rope tied in an ornate looped runner's knot, with a small green bead in its middle",
    "moonthread_circlet": "one slender elven circlet of twined silver threads with a pale blue moonstone at the brow",
    "stormglass_circlet": "one slender elven circlet of dark gold with jagged violet storm glass at the brow, faint sparks inside the glass",
    "thistledown_cloak": "one hooded cloak of soft pale lilac cloth with a white thistledown collar, hanging on a wooden stand",
    "hollowmist_cloak": "one hooded cloak of ragged grey-green cloth whose hem frays into pale mist, hanging on a wooden stand",
    "full_plate": "one polished steel breastplate with layered pauldrons and leaf-shaped engraving, empty, as if worn by an invisible man",
    "elven_plate": "one slender elven breastplate of pale blue enamelled steel with gold leaf-shaped edges, layered pauldrons and a pointed waist, empty, as if worn by an invisible man",
    "magic_shield": "one tall heater shield of violet enamel with a gold rim and a large pale pink crystal in its middle, seen from the front",
    "fire_scroll": "one rolled parchment scroll tied with a red ribbon, sealed in red wax marked with a flame, its lower edge singed",
    "wisplight_scroll": "one rolled parchment scroll tied with a blue ribbon, sealed in blue wax marked with a small star",
    "dewcatch_torc": "one open silver neck torc hung with small round silver cups, each holding a blue drop",
    "chart": "one large parchment map half unrolled, with inked roads, hills and trees on it, a brass compass lying on its corner",
}
WARE_WORDS = (". Exactly one object, large, filling the canvas, upright, its foot at the bottom edge. Highly detailed pixel art of a fantasy shop's ware, "
              "crisp one-pixel detail, dark outline, rich but natural colours, warm lamplight from the upper left, seen straight from the front. "
              "Nothing else: no table, no shadow, no hands, no text.")
WARE_SIDE = 96

KEY = (255, 0, 255, 255)
INK = " Highly detailed pixel art, crisp one-pixel detail, dark fantasy, muted natural colours, light from the upper left, seen straight from the front, flat orthographic view, no perspective. No people, no text."


def frame():
    """The frame every menu wears: a slim band with the Ylden's leaves in its corners, open in the middle.
    The paint comes out wider than the blockout (a 24 texel band came back 43), so this one is drawn too thin."""
    im = Image.new("RGBA", (512, 384), KEY)
    d = ImageDraw.Draw(im)
    d.rectangle((22, 22, 489, 361), fill=(92, 64, 44, 255))
    d.rectangle((25, 25, 486, 358), fill=(130, 92, 58, 255))
    d.rectangle((34, 34, 477, 349), fill=KEY)
    leaf, vein = (196, 140, 62, 255), (110, 70, 34, 255)
    shapes = (((-14, -14), (2, -16), (16, 0), (6, 9), (-9, 5)), ((8, -10), (26, -12), (42, -2), (26, 7), (10, 5)), ((-10, 8), (-12, 26), (-2, 42), (7, 26), (5, 10)))
    for cx, sx in ((28, 1), (483, -1)):
        for cy, sy in ((28, 1), (355, -1)):
            for pts in shapes:
                d.polygon([(cx + sx * x, cy + sy * y) for x, y in pts], fill=leaf, outline=vein)
    return im


def counter(kind):
    """The wall behind a shop's counter and the counter's top, which the chosen ware stands on (y 184)."""
    def draw():
        im = Image.new("RGBA", (648, 224), (30, 25, 36, 255))
        d = ImageDraw.Draw(im)
        for x in range(0, 648, 54):
            d.line((x, 0, x, 184), fill=(22, 18, 28, 255), width=2)
        for y in (64, 128):
            d.rectangle((236, y, 647, y + 7), fill=(52, 40, 40, 255))
        thing = (44, 36, 46, 255)
        for i, x in enumerate(range(250, 640, 44)):
            for y in (64, 128):
                h = 22 + (i * 7 + y) % 18
                if kind == "arms":
                    d.polygon([(x, y - h), (x + 26, y - h), (x + 22, y - 8), (x + 13, y), (x + 4, y - 8)], fill=thing)
                elif kind == "charts":
                    d.rectangle((x, y - 10, x + 34, y), fill=thing)
                    d.rectangle((x + 5, y - 20, x + 30, y - 10), fill=thing)
                else:
                    d.rectangle((x + 4, y - h, x + 24, y), fill=thing)
        d.rectangle((0, 184, 647, 191), fill=(150, 108, 68, 255))
        d.rectangle((0, 192, 647, 223), fill=(86, 58, 42, 255))
        return im
    return draw


COUNTER = ("The inside of a small dark fantasy shop, painted exactly over the blockout: the back wall and, along the bottom, the thick worn top edge and front of a long wooden counter. "
           "The counter runs level from the left edge to the right edge; its top is warm lamplit oak, nicked and polished by use. Nothing at all stands on the counter. "
           "The back wall is very dark aged timber planks, almost black, in shadow. The left third of the wall is bare planks with a soft warm pool of lamplight on them. "
           "On the right two thirds hang two long shelves, deep in shadow, holding %s. Everything on the shelves is very dark, low in contrast and quiet, only faint edges catching the light, so pale words can be read over it." + INK)
SCENES = {
    "frame": (frame, "An ornate empty rectangular picture frame for a fantasy game's menu, painted exactly over the blockout. "
              "It is a very slim, thin band of dark polished root wood, only 20 pixels wide, with one thin worn gold inlay line running all the way along the middle of each side. "
              "In each of the four corners a small cluster of three carved oak leaves in old gilded bronze, with veins, lies over the band. The four sides between the corners are plain, straight, even and unbroken. "
              "The middle of the frame is empty. Everything inside the frame and everything outside it is one perfectly flat pure magenta (#ff00ff) background, with no shadow and no glow on it." + INK,
              "blockout at final size on a flat magenta key: keep the exact place and width of the wooden band and the gold leaves in the four corners, and paint the finished frame over it"),
    "counter_arms": (counter("arms"), COUNTER % "old shields, helmets, a rack of swords and folded leather", "blockout at final size: keep the counter's straight top edge, the two shelves on the right and the bare wall on the left"),
    "counter_goods": (counter("goods"), COUNTER % "clay jars, stoppered bottles, baskets of roots, bunches of dried herbs and rings of keys", "blockout at final size: keep the counter's straight top edge, the two shelves on the right and the bare wall on the left"),
    "counter_charts": (counter("charts"), COUNTER % "stacks of rolled parchment, leather map tubes, old books and a small brass globe", "blockout at final size: keep the counter's straight top edge, the two shelves on the right and the bare wall on the left"),
}


def ware(item_id):
    body = {"description": "A picture of " + WARES[item_id] + WARE_WORDS, "image_size": {"width": WARE_SIDE, "height": WARE_SIDE}, "no_background": True}
    return post("create-image-pro-flash", body, f"shop/wares/{item_id}", f"{item_id}: a ware for the shop's counter. Subscription generations")


def scene(name):
    make, words, usage = SCENES[name]
    im = make()
    dims = {"width": im.width, "height": im.height}
    ref = {"image": {"type": "base64", "base64": b64(im), "format": "png"}, "size": dims, "usage_description": usage}
    return post("generate-image-v2", {"description": words, "image_size": dims, "no_background": False, "reference_images": [ref]},
                f"shop/{name}/paint", f"{name}, over a blockout. Subscription generations")


MAKERS = {"--keepers": keeper, "--wares": ware, "--scenes": scene}


def main():
    jobs, make = [], None
    for a in sys.argv[1:]:
        if a in MAKERS:
            make = MAKERS[a]
        elif make:
            jobs.append((make, a))
    if jobs:
        # PixelLab runs ten at a time and turns the eleventh away.
        with ThreadPoolExecutor(9) as pool:
            for (_, name), ok in zip(jobs, pool.map(lambda j: j[0](j[1]), jobs)):
                print(name, "ok" if ok else "FAILED")
        return
    if "--sheet" not in sys.argv:
        sys.exit(__doc__)
    pics = [make() for make, _, _ in SCENES.values()]
    out = Image.new("RGBA", (max(p.width for p in pics), sum(p.height + 8 for p in pics)), (60, 60, 80, 255))
    y = 0
    for p in pics:
        out.alpha_composite(p, (0, y))
        y += p.height + 8
    out.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
