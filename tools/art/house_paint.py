#!/usr/bin/env python3
"""Asks PixelLab for a town's painted house (design bible 12.213), painted over a blockout.

A house is painted to the hero: he is 118 px tall in a picture, so a door is 132 px by 68, twice as
tall as it is wide. A picture given as a guide drags the size and the door along with it (the first
two trials of 2026-12-28), and words alone do not hold a size, so each house gets only a blockout:
flat shapes at the final size for its wall, roof, door and windows. 25 generations a picture.

Usage: python3 tools/art/house_paint.py --sheet OUT.png        draw the blockouts, spend nothing
       python3 tools/art/house_paint.py --paint NAME [NAME...]  paint into art/pixellab/houses/<name>/
Copy the take you keep to houses/<name>/base.png, measure its door and panes into HOUSES in
house_fronts.py, and run that. Describe pale plaster only with timber or a door round it: a flat
pale wall is taken for background and cut out.
"""
import base64
import io
import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
WALL, ROOF, DOOR, PANE = (150, 140, 130, 255), (110, 80, 55, 255), (70, 100, 140, 255), (240, 190, 80, 255)
HEAD = "A large detailed pixel art %s filling the whole canvas, seen strictly from the front, flat orthographic elevation, no perspective, no side wall visible. "
DOOR_IS = "exactly where the blue box is: about {w} pixels wide and {h} pixels tall, twice as tall as wide, "
TAIL = (" The base is straight and level along the bottom edge. Fine one-pixel detail, dark outline, muted natural colours, "
        "light from the upper left, dark fantasy side-scroller. No ground, no people, no text.")
USAGE = ("blockout at final size: keep the exact size and position of the door (blue), windows (yellow), wall (grey) and roof (brown), "
         "and paint the finished building over it")

# name: size, wall polygon, roof polygons, door box, window boxes, what it is, and the rest of the words.
SPECS = {
    "amberlee_stump": ((320, 448), [(70, 60), (250, 60), (256, 270), (312, 443), (8, 443), (64, 270)], [[(70, 62), (92, 14), (140, 50), (190, 8), (250, 62)]],
        (122, 295, 198, 443), [(138, 104, 182, 172), (224, 306, 260, 346)], "house inside a huge broken tree stump",
        "A thick trunk of dull dark umber brown ridged bark, a splintered broken top with moss, wide roots flaring at the base. At the bottom centre a broad round-topped front door of pale oak planks set in the bark, " + DOOR_IS +
        "with an iron ring. A small round window right of the door, a pale wooden balcony round the trunk well above the door, a tall arched window over the balcony, both windows glowing warm yellow. Pale shelf fungus on the left of the trunk, one bare branch on the right."),
    "amberlee_root": ((448, 352), [(60, 190), (130, 90), (310, 90), (390, 190), (400, 347), (50, 347)], [[(4, 347), (30, 160), (110, 50), (224, 10), (340, 50), (420, 160), (444, 347), (394, 347), (376, 200), (300, 100), (224, 76), (140, 100), (74, 200), (56, 347)]],
        (104, 197, 180, 347), [(256, 212, 344, 272), (200, 116, 244, 160)], "cottage under a giant arching tree root",
        "One giant brown mossy tree root arches over the whole cottage as its roof and comes down to the ground on both sides. Under it a wall of small rust-brown clay bricks, laid close between dark oak timbers so no gap shows, on a grey fieldstone footing. Left of centre a broad front door of green planks in a grey stone frame, " + DOOR_IS +
        "with an iron ring and a small brass bell beside it. A wide window right of the door with a flower box under it, a small diamond window high in the gable, both glowing warm yellow."),
    "amberlee_shop": ((416, 384), [(50, 200), (110, 100), (300, 100), (366, 200), (370, 379), (46, 379)], [[(4, 379), (24, 180), (100, 60), (208, 12), (316, 60), (392, 180), (412, 379), (360, 379), (346, 200), (280, 110), (208, 84), (130, 110), (66, 200), (52, 379)]],
        (246, 245, 314, 377), [(90, 236, 206, 310), (184, 124, 232, 172)], "village grocer's shop grown inside a hollow tree burl",
        "Thick twisting brown roots with moss and ferns make its roof and sides, round a front of warm honey-brown boards. Right of centre a broad round-topped front door of brown planks with a carved leaf on it, " + DOOR_IS +
        "with an iron ring. Left of it a wide shop window of eight panes with jars and herbs in it, under a green and cream striped awning, and a round window high above, both glowing warm yellow."),
    "lampwick_keysmith": ((352, 416), [(36, 160), (316, 160), (316, 230), (300, 230), (300, 411), (52, 411), (52, 230), (36, 230)], [[(8, 160), (90, 40), (262, 40), (344, 160)], [(50, 90), (50, 16), (92, 16), (92, 60)]],
        (196, 279, 264, 411), [(84, 296, 148, 356), (76, 176, 108, 208), (244, 176, 276, 208)], "locksmith's town house of two floors",
        "A steep mossy slate roof with a stone chimney. The upper floor is grey-green boards between dark timbers and juts out on brackets, and a very large iron key hangs on it as a sign. The ground floor is dark wet grey stone. Right of centre a broad round-topped front door of dark teal planks with iron bands in a pale stone arch, " + DOOR_IS +
        "with an iron ring. Left of it one barred window, and two small square windows on the upper floor, all glowing warm yellow."),
    "lampwick_widow": ((448, 360), [(40, 170), (408, 170), (414, 355), (34, 355)], [[(10, 190), (60, 80), (150, 30), (300, 30), (390, 80), (438, 190), (400, 205), (224, 185), (48, 205)]],
        (190, 222, 258, 355), [(84, 232, 140, 288), (308, 232, 364, 288)], "widow's cottage",
        "Thick brown thatched roof with a few green ferns growing in it, off-white lime-washed plaster walls, a grey fieldstone footing, a stone chimney on the right of the roof. In the middle a broad front door of weathered blue planks in a dark oak frame, " + DOOR_IS +
        "with a dried-flower wreath, two iron strap hinges and an iron latch. One square window with candles left of the door and one with curtains right of it, warm yellow light. A low wooden bench under the right window."),
    "lampwick_lamplighter": ((256, 456), [(16, 180), (240, 180), (248, 455), (8, 455)], [[(0, 186), (128, 0), (255, 186)]],
        (28, 291, 112, 455), [(150, 300, 200, 384), (104, 100, 152, 148)], "tall narrow lamplighter's house",
        "A very steep dark slate gable with a small iron chimney. Cream plaster between dark oak timbers. Three lit iron lanterns hang in a row from a beam above the door. At the lower left a broad front door of dark brown planks, " + DOOR_IS +
        "with iron strap hinges and an iron ring. Right of it a window of eight small panes, and a round window high in the gable, both glowing warm yellow. A ladder leans on the right corner."),
    "polesend_tavern": ((456, 340), [(30, 140), (426, 140), (426, 328), (30, 328)], [[(4, 160), (60, 40), (396, 40), (452, 160)], [(60, 60), (60, 8), (100, 8), (100, 50)]],
        (190, 174, 268, 326), [(66, 200, 150, 258), (290, 74, 326, 104)], "waterside tavern on low stilts",
        "A thick shaggy mossy reed thatch roof with a stone chimney on the left and a small dormer window. Walls of wet grey-green boards. In the middle a broad front door of dark brown planks in an oak frame, " + DOOR_IS +
        "with iron strap hinges and an iron ring. A wide window of six panes left of it over two ale barrels, glowing warm yellow like the dormer. A large wooden tankard hangs from an iron bracket on the right. Short timber pile ends show along the very bottom."),
    "polesend_ferry": ((416, 320), [(36, 130), (380, 130), (380, 308), (36, 308)], [[(6, 150), (40, 80), (130, 36), (208, 26), (290, 36), (376, 80), (410, 150)]],
        (78, 174, 146, 306), [(212, 196, 276, 252), (188, 66, 228, 106)], "ferryman's hut roofed with an upturned boat",
        "The whole roof is one upturned old wooden boat hull, its keel along the top, hung with green weed. Walls of silver-grey driftwood boards standing upright. Left of centre a broad front door of olive-green planks, " + DOOR_IS +
        "with iron strap hinges and an iron ring. Right of it a window with open shutters, and a round porthole in the boat, both glowing warm yellow. A coil of rope hangs by the door and two crossed oars lean at the right. Short timber pile ends show along the very bottom."),
    "sylvarre_bower": ((384, 420), [(80, 180), (192, 70), (304, 180), (320, 415), (64, 415)], [[(20, 415), (40, 200), (192, 10), (344, 200), (364, 415), (310, 415), (296, 200), (192, 80), (88, 200), (74, 415)]],
        (158, 283, 226, 415), [(168, 150, 216, 222), (100, 300, 128, 372), (256, 300, 284, 372)], "elven house grown from living white branches",
        "Two pale living branches with green leaves rise from the ground and twine to a point overhead, round a wall of carved ivory wood. In the middle a broad front door of green planks with a pointed arch, " + DOOR_IS +
        "with a slender silver handle. A narrow pointed window on each side of it and a large leaf-shaped window above it, all glowing warm amber. A round leaf-silk lantern hangs on each side."),
    "sylvarre_weaver": ((400, 348), [(40, 170), (360, 170), (372, 343), (28, 343)], [[(8, 200), (70, 90), (200, 14), (330, 90), (392, 200), (300, 170), (200, 180), (100, 170)]],
        (166, 211, 234, 343), [(70, 222, 138, 290), (180, 110, 220, 150)], "elven weaver's hut woven from willow",
        "Its roof is a few enormous green leaves laid over each other. Its round walls are woven from brown willow withies like a basket. In the middle a broad round-topped front door of pale birch planks with a carved bird, " + DOOR_IS +
        "with a bronze ring. A large round window left of it and a small round one above it, both glowing warm yellow. Right of the door three long woven cloths, blue, wine red and ochre, hang from a rail."),
    "carillon_armorer": ((352, 416), [(40, 190), (312, 190), (312, 411), (40, 411)], [[(8, 200), (176, 70), (344, 200)], [(146, 100), (146, 40), (176, 10), (206, 40), (206, 100)]],
        (84, 279, 152, 411), [(218, 280, 266, 370), (156, 136, 196, 176)], "armorer's house of pale stone",
        "A steep blue-grey slate gable, with a small open belfry on its peak holding one bronze bell. Walls of pale lavender-grey cut stone. Left of centre a broad front door of dark blue planks with a pointed arch, " + DOOR_IS +
        "with iron strap hinges and an iron ring. Right of it a tall pointed window, and a round window in the gable, both glowing warm yellow. A round steel shield hangs on the wall between the door and the window."),
    "carillon_grocer": ((448, 400), [(16, 170), (120, 170), (120, 216), (420, 216), (430, 395), (6, 395)], [[(0, 176), (68, 0), (136, 176)], [(110, 226), (130, 110), (366, 110), (447, 226)]],
        (138, 243, 216, 395), [(252, 280, 376, 350), (50, 206, 84, 268)], "baker and grocer's shop with a round corner turret",
        "Walls of purple-grey stone. On the left a round stone turret with a tall pointed slate cone roof, on the right a lower slate roof with a stone chimney. In the middle a broad round-topped front door of golden oak planks, " + DOOR_IS +
        "with iron cross hinges and an iron ring. Right of it a wide shop window with loaves in it under a wine red striped awning, and a narrow arched window in the turret, both glowing warm yellow. Three small bronze bells hang from the right end of the eaves."),
    "kettleforge_larder": ((400, 352), [(20, 130), (380, 130), (394, 351), (6, 351)], [[(0, 140), (44, 44), (356, 44), (400, 140)], [(270, 60), (270, 8), (306, 8), (306, 60)]],
        (146, 199, 254, 351), [(40, 222, 118, 288), (282, 222, 360, 288)], "dwarven larder house, squat and heavy",
        "A low heavy roof of riveted verdigris copper plates with a copper stovepipe. Walls of huge dark basalt blocks held by riveted bronze bands. In the middle a massive square front door of iron-bound dark oak, exactly where the blue box is: about {w} pixels wide and {h} pixels tall, under a thick stone lintel, with a bronze ring. A wide low window on each side, glowing warm orange, with hams and sausages hanging inside."),
    "kettleforge_infirmary": ((416, 320), [(26, 120), (390, 120), (398, 315), (18, 315)], [[(6, 134), (70, 40), (346, 40), (410, 134)]],
        (162, 189, 254, 315), [(60, 206, 124, 262), (292, 206, 356, 262), (188, 70, 228, 110)], "dwarven infirmary, squat and heavy",
        "A low heavy roof of riveted copper plates gone green, with a small round window in it. Walls of pale grey cut stone held by riveted copper bands. In the middle a massive front door of copper-bound pale oak, exactly where the blue box is: about {w} pixels wide and {h} pixels tall, under a thick stone arch, with a bronze ring. One square window on each side, all windows glowing warm yellow. Bunches of drying green herbs hang by the door, and a copper lamp over it."),
}


def blockout(name):
    size, wall, roofs, door, panes, _, _ = SPECS[name]
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon(wall, fill=WALL)
    for r in roofs:
        d.polygon(r, fill=ROOF)
    for p in panes:
        d.rectangle(p, fill=PANE)
    d.rectangle(door, fill=DOOR)
    return im


def request(name):
    size, _, _, door, _, what, words = SPECS[name]
    words = words.format(w=door[2] - door[0], h=door[3] - door[1])
    png = io.BytesIO()
    blockout(name).save(png, "PNG")
    dims = {"width": size[0], "height": size[1]}
    ref = {"image": {"type": "base64", "base64": base64.b64encode(png.getvalue()).decode(), "format": "png"}, "size": dims, "usage_description": USAGE}
    return {"description": HEAD % what + words + TAIL, "image_size": dims, "no_background": True, "reference_images": [ref]}


def main():
    if "--sheet" in sys.argv:
        out = Image.new("RGBA", (460 * 5, 460 * 3), (60, 60, 80, 255))
        for i, n in enumerate(SPECS):
            b = blockout(n)
            out.alpha_composite(b, ((i % 5) * 460, (i // 5 + 1) * 460 - b.height - 4))
        out.save(sys.argv[sys.argv.index("--sheet") + 1])
    elif "--paint" in sys.argv:
        jobs = []
        for n in sys.argv[sys.argv.index("--paint") + 1 :]:
            f = Path(tempfile.mkdtemp()) / "request.json"
            f.write_text(json.dumps(request(n)))
            jobs.append((n, subprocess.Popen([sys.executable, str(HERE / "pixellab.py"), "post", "generate-image-v2", str(f), f"houses/{n}/paint",
                f"House repaint at the hero's scale, {n}, over a blockout. Subscription generations"])))
        for n, j in jobs:
            print(n, "ok" if j.wait() == 0 else "FAILED")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
