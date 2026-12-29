class_name HudLayout
extends RefCounted

## Where the Hud's parts sit on the 1920 x 1080 screen, each placed from its
## neighbours so that none runs under another: the header's bars and the column
## beside them, the conversation between that column and the camera panel at
## home (PanelPlace), and the answer cards in the conversation. And the sizes at
## which a text fits its place (a longer translation is drawn smaller).

## The bars of her experience, reputation and health, and beside them the
## column of the reputation's step ("1 of 15") and the points kept.
const BARS := Rect2(190.0, 68.0, 300.0, 102.0)
const STEP_COLUMN := Rect2(BARS.end.x + 15.0, 104.0, 120.0, 52.0)
## The conversations: right of the header's column, left of the camera panel
## at home, with a gap to each; two answer cards side by side.
const TALK_GAP := 24.0
const TALK := Rect2(
    STEP_COLUMN.end.x + TALK_GAP,
    150.0,
    PanelPlace.SPOTS[0].x - TALK_GAP - STEP_COLUMN.end.x - TALK_GAP,
    150.0
)
const CARD_GAP := 40.0


## The size (at most `size`) at which a line of text is no wider than `width`.
static func fit(font: Font, text: String, size: int, width: float) -> int:
    var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    return size if wide <= width else maxi(int(size * width / wide), 1)


## The size (at most `size`, at least 60 % of it) at which the text, wrapped,
## fits the box.
static func fit_lines(font: Font, text: String, size: int, box: Vector2) -> int:
    var smallest := ceili(size * 0.6)
    while size > smallest:
        var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.x, size).y
        if tall <= box.y:
            break
        size -= 1
    return size


## The two answer cards of a conversation, side by side under its line.
static func answer_cards() -> Array[Rect2]:
    var width := (TALK.size.x - CARD_GAP) * 0.5
    return [
        Rect2(TALK.position + Vector2(0.0, 100.0), Vector2(width, 170.0)),
        Rect2(TALK.position + Vector2(width + CARD_GAP, 100.0), Vector2(width, 170.0)),
    ]
