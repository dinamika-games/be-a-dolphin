class_name HudLayout
extends RefCounted

## Where the Hud's parts sit on the 1920 x 1080 screen, each placed from its
## neighbours so that none runs under another: the header's bars and the column
## beside them, the conversation between that column and the camera panel at
## home (PanelPlace), and the answer cards in the conversation. (The sizes at
## which a text fits its place: TextFit.)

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
const CARD_HEIGHT := 170.0


## The two answer cards of a conversation, side by side under its question
## (`drop`: lower, under a question of more lines; TextFit.QUESTION).
static func answer_cards(drop: float = 0.0) -> Array[Rect2]:
    var width := (TALK.size.x - CARD_GAP) * 0.5
    var top := TALK.position + Vector2(0.0, 100.0 + drop)
    return [
        Rect2(top, Vector2(width, CARD_HEIGHT)),
        Rect2(top + Vector2(width + CARD_GAP, 0.0), Vector2(width, CARD_HEIGHT)),
    ]
