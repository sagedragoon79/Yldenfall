class_name SoftGlow
extends RefCounted
## The air lit round a small light (design bible 12.211). The pass 785 grade read
## the lamps as "ringed halos that light nothing": every lamp, candle, stele, chest
## and shrine drew two or three flat discs, one on the next, and the eye took each
## disc's edge for a ring. A glow is now one falloff in fine tones, the stillglass
## foe's (12.108), so it is brightest at the flame and has no edge anywhere.
##
## A glow breathes by its alpha and never by its reach: the texture is made once
## for each reach, and a scaled one would crawl.


## Draws a glow on `ci` about `at`, reaching `reach` px, `alpha` at its centre.
static func draw(ci: CanvasItem, at: Vector2, reach: float, color: Color, alpha: float) -> void:
	if alpha <= 0.0 or reach < 1.0:
		return
	var half := Vector2.ONE * roundf(reach)
	ci.draw_texture_rect(FoeGlow.texture_for(half), Rect2(at.round() - half, half * 2.0), false, Color(color, minf(alpha, 1.0)))
