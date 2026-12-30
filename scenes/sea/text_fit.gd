class_name TextFit
extends RefCounted

## How a text goes into its box so that all of it is seen, in every language
## (TODO.md, section 11): a line shrinks to its width; a paragraph wraps, then
## shrinks, and if it still does not fit, its box grows downwards. Never
## smaller than a child still reads (`smallest`), never taller than leaves the
## sea in sight (`tallest`). One function decides the size (`line`,
## `paragraph`): the Hud draws by it and dev/rules/test_text_fit.gd checks
## every text of the game by it, so that the two never disagree.
##
## A box: the size of the letters, the smallest they may shrink to, the width,
## and for a paragraph the height of the text as drawn and the most it may grow
## to (a line has no height).

## What the characters say in passing (World.remark), under its speaker.
const REMARK := {
    "size": 26,
    "smallest": 20,
    "width": HudLayout.TALK.size.x - 160.0 - 36.0,
    "height": 74.0,
    "tallest": 200.0,
}
## Who makes the remark, over it.
const REMARK_WHO := {"size": 22, "smallest": 16, "width": REMARK["width"]}
## A line of a conversation on its card, under the speaker's name.
const TALK_LINE := {
    "size": 30,
    "smallest": 22,
    "width": HudLayout.TALK.size.x - 48.0,
    "height": 90.0,
    "tallest": 270.0,
}
## The speaker's name on the card.
const SPEAKER := {"size": 28, "smallest": 18, "width": TALK_LINE["width"]}
## The question over the answer cards (white, over the sea): it pushes the
## cards down if it needs more lines.
const QUESTION := {
    "size": 32,
    "smallest": 22,
    "width": HudLayout.TALK.size.x - 48.0,
    "height": 90.0,
    "tallest": 160.0,
}
## The title of the mission offered, over the answer cards.
const OFFER_TITLE := {"size": 40, "smallest": 26, "width": HudLayout.TALK.size.x}
## An answer on its card (HudLayout.answer_cards, less the margins).
const ANSWER := {
    "size": 30,
    "smallest": 20,
    "width": (HudLayout.TALK.size.x - HudLayout.CARD_GAP) * 0.5 - 40.0,
    "height": HudLayout.CARD_HEIGHT - 30.0,
    "tallest": HudLayout.CARD_HEIGHT - 30.0,
}
## Under each card: which elbow picks it.
const ELBOW := {
    "size": 22, "smallest": 16, "width": (HudLayout.TALK.size.x - HudLayout.CARD_GAP) * 0.5
}
## Under the cards ("Keep your hand up...") and over the partner's cards.
const TALK_HINT := {"size": 28, "smallest": 18, "width": HudLayout.TALK.size.x}
## The break after a night with the pod: its line beside the sun.
const BREAK := {
    "size": 32,
    "smallest": 22,
    "width": HudLayout.TALK.size.x - 200.0,
    "height": 200.0,
    "tallest": 260.0,
}
const BREAK_BUTTON := {"size": 30, "smallest": 18, "width": HudLayout.TALK.size.x * 0.6}
const BREAK_SPEAKER := {"size": 28, "smallest": 18, "width": BREAK["width"]}
## A toast at the right, under the camera panel: on two lines if it needs them.
const TOAST := {
    "size": 26,
    "smallest": 18,
    "width": PanelPlace.SIZE.x,
    "height": 36.0,
    "tallest": 64.0,
}
## The missions going on, at the top in the middle: the title, and what to do
## (two lines if it needs them).
const OBJECTIVE_TITLE := {"size": 28, "smallest": 20, "width": 800.0}
const OBJECTIVE := {
    "size": 24,
    "smallest": 18,
    "width": 800.0,
    "height": 34.0,
    "tallest": 56.0,
}
## Under the first objective (and under the game of tag): how to do it, in
## the body's moves (MissionStep.hint_text); between the header's column and
## the camera panel at home, on up to three lines.
const HINT := {
    "size": 22,
    "smallest": 17,
    "width": 620.0,
    "height": 30.0,
    "tallest": 86.0,
}
## The header: her name and level, her reputation's step, her standing with
## the other pods, what she carries; the step "1 of 15" beside the bar.
const HEADER_NAME := {
    "size": 30,
    "smallest": 20,
    "width": HudLayout.STEP_COLUMN.end.x - HudLayout.BARS.position.x,
}
const HEADER_STEP := {"size": 30, "smallest": 20, "width": HudLayout.BARS.size.x}
## (The pods' lines are under the step's column: as wide as her name's.)
const HEADER_POD := {"size": 20, "smallest": 14, "width": HEADER_NAME["width"]}
const HEADER_CARRYING := {"size": 22, "smallest": 16, "width": HudLayout.BARS.size.x}
const STEP_COLUMN := {"size": 20, "smallest": 14, "width": HudLayout.STEP_COLUMN.size.x}
## The game of tag at the top in the middle (in place of the objectives).
const TAG_LINE := {"size": 34, "smallest": 22, "width": 800.0}
const TAG_SCORE := {"size": 24, "smallest": 18, "width": 800.0}
## The distance on the arrow to the target.
const DISTANCE := {"size": 24, "smallest": 16, "width": 120.0}
## Under the map: the fishermen's heat and the show.
const FISHERMEN := {"size": 20, "smallest": 14, "width": 110.0}
const SHOW := {"size": 24, "smallest": 16, "width": 280.0}
## The wind in the map's corner.
const WIND := {"size": 20, "smallest": 14, "width": 80.0}
## Resting: breathe in and out, the seconds left.
const BREATHE := {"size": 34, "smallest": 22, "width": 600.0}
const REST_LEFT := {"size": 26, "smallest": 18, "width": 600.0}
## What made her faint, over the dark (FaintCard), across the screen.
const FAINT_CAUSE := {"size": 40, "smallest": 26, "width": 1800.0}
const FAINT_WHAT := {"size": 30, "smallest": 20, "width": 1800.0}

## How much smaller a paragraph may be drawn before its box grows.
const GIVE := 0.85
## How a long word breaks when a line cannot hold it (a name, a German word).
const BREAKS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE


## A paragraph laid out: the size of its letters, the height of the text (the
## box grown to it if need be), and whether all of it is in the box.
class Laid:
    var size := 0
    var height := 0.0
    var fits := true


## The size (at most the box's, at least its smallest) at which a line of text
## is no wider than the box; `size` instead of the box's (a bigger toast).
static func line(font: Font, text: String, box: Dictionary, size: int = 0) -> int:
    var largest := size if size > 0 else int(box["size"])
    var smallest := mini(int(box["smallest"]), largest)
    var width: float = box["width"]
    if _wide(font, text, largest) <= width:
        return largest
    # The largest size that fits, by halving (the width grows with the size).
    var low := smallest
    var high := largest
    while low < high:
        var middle := (low + high + 1) / 2
        if _wide(font, text, middle) <= width:
            low = middle
        else:
            high = middle - 1
    return low


## Whether a line of text, at the size `line` picks, is no wider than its box.
static func line_fits(font: Font, text: String, box: Dictionary) -> bool:
    return _wide(font, text, line(font, text, box)) <= float(box["width"])


## The size and height at which a paragraph fits its box, wrapped: in the
## box's height, a little smaller if need be (to `GIVE` of its size); else
## the box grows, up to its tallest, at the largest size that fits there
## (bigger letters read better than a smaller box); else at the smallest
## size, as tall as it needs, and it does not fit. `size` instead of the
## box's: a bigger toast, in a box as much taller.
static func paragraph(font: Font, text: String, box: Dictionary, size: int = 0) -> Laid:
    var laid := Laid.new()
    var largest := size if size > 0 else int(box["size"])
    var smallest := mini(int(box["smallest"]), largest)
    var width: float = box["width"]
    var taller := float(largest) / float(box["size"])
    var height: float = float(box["height"]) * taller
    var tallest: float = float(box["tallest"]) * taller
    laid.size = _largest(font, text, maxi(ceili(largest * GIVE), smallest), largest, width, height)
    if laid.size == 0:
        laid.size = _largest(font, text, smallest, largest, width, tallest)
    if laid.size == 0:
        laid.size = smallest
        laid.fits = false
    laid.height = maxf(height, _block(font, text, laid.size, width).y)
    return laid


## The largest size from `low` to `high` at which the text, wrapped to
## `width`, is no taller than `height` (0 if none).
static func _largest(
    font: Font, text: String, low: int, high: int, width: float, height: float
) -> int:
    if not _holds(font, text, low, width, height):
        return 0
    while low < high:
        var middle := (low + high + 1) / 2
        if _holds(font, text, middle, width, height):
            low = middle
        else:
            high = middle - 1
    return low


static func _holds(font: Font, text: String, size: int, width: float, height: float) -> bool:
    var measured := _block(font, text, size, width)
    return measured.y <= height and measured.x <= width


## Draw a paragraph laid out by `paragraph`, its top at `top_left` (from the
## right in Arabic, or centred), with an `outline` over the sea.
static func draw_paragraph(
    canvas: CanvasItem,
    font: Font,
    top_left: Vector2,
    text: String,
    box: Dictionary,
    laid: Laid,
    colour: Color,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
    outline := Color.TRANSPARENT
) -> void:
    if Languages.is_right_to_left() and align == HORIZONTAL_ALIGNMENT_LEFT:
        align = HORIZONTAL_ALIGNMENT_RIGHT
    # (A dark outline where the text is over the sea, not on a card.)
    if outline.a > 0.0:
        canvas.draw_multiline_string_outline(
            font,
            top_left + Vector2(0.0, font.get_ascent(laid.size)),
            text,
            align,
            float(box["width"]),
            laid.size,
            -1,
            6,
            outline,
            BREAKS
        )
    canvas.draw_multiline_string(
        font,
        top_left + Vector2(0.0, font.get_ascent(laid.size)),
        text,
        align,
        float(box["width"]),
        laid.size,
        -1,
        colour,
        BREAKS
    )


## A text as it is drawn: in Arabic from the right (Languages.directed).
static func shown(text: String) -> String:
    return Languages.directed(text)


static func _wide(font: Font, text: String, size: int) -> float:
    return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _block(font: Font, text: String, size: int, width: float) -> Vector2:
    return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, BREAKS)
