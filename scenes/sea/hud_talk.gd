class_name HudTalk
extends RefCounted

## The parts of the HUD (Hud) where the sea speaks: the conversations with
## their answer cards, the break after a night with the pod, the remarks made
## in passing and the toasts. Every text in its box, whole (TextFit): a longer
## one is drawn smaller, and if it still needs more room, its card grows.

## The part of an answer already filled by the hand held up.
const FILLED := Color(0.55, 0.88, 0.5)


static func draw_conversation(hud: Hud, talk: Conversation) -> void:
    var rect := Hud.TALK
    # The partner's cards in the second player's colour, with their name.
    var frame := Hud.INK
    if talk.for_partner:
        frame = StartStyle.PLAYER_COLOURS[1]
        var tag := Rect2(rect.position + Vector2(0.0, -46.0), Vector2(rect.size.x, 40.0))
        hud.draw_rect(tag, Color(frame, 0.9))
        hud.write_fit(
            tag.position + Vector2(0.0, 30.0),
            Grammar.format(hud.tr("For {name}: the second player picks"), {"name": hud.name_of(1)}),
            TextFit.TALK_HINT,
            Hud.INK,
            HORIZONTAL_ALIGNMENT_CENTER,
            26
        )
    if talk.index < talk.lines.size() or talk.answers.is_empty():
        if talk.purpose == "break":
            _draw_break(hud, talk, rect)
            return
        # The card grows down under a long line.
        var laid := hud.lay(talk.line(), TextFit.TALK_LINE)
        rect.size.y += laid.height - float(TextFit.TALK_LINE["height"])
        hud.draw_rect(rect, Hud.PAPER)
        hud.draw_rect(rect, frame, false, 4.0)
        if talk.speaker_name != "":
            hud.write_fit(
                rect.position + Vector2(24, 40),
                talk.speaker_name,
                TextFit.SPEAKER,
                Color(0.15, 0.35, 0.6)
            )
        hud.draw_laid(
            rect.position + Vector2(24, 50), talk.line(), TextFit.TALK_LINE, laid, Hud.INK
        )
        return
    # The answers: a hand held up fills the one on its side.
    var drop := 0.0
    if talk.purpose == "pick":
        var question := talk.lines[talk.lines.size() - 1]
        var laid := hud.lay(question, TextFit.QUESTION)
        drop = laid.height - float(TextFit.QUESTION["height"])
        hud.draw_laid(rect.position + Vector2(24, 0), question, TextFit.QUESTION, laid, Color.WHITE)
    elif talk.mission != null:
        hud.write_fit(
            rect.position + Vector2(0, 60),
            hud.tr(talk.mission.title),
            TextFit.OFFER_TITLE,
            Hud.GOLD,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    # Only one of two players answers: how to do it speaks to that one alone.
    var addressed := Grammar.addressed
    Grammar.addressed = 1 if talk.for_partner else 0
    var left := hud.tr("← lift your left hand")
    var right := hud.tr("lift your right hand →")
    var keep_up := hud.tr("Keep your hand up until the card is full.")
    Grammar.addressed = addressed
    var cards := HudLayout.answer_cards(drop)
    for k in 2:
        var card := cards[k]
        # (With the hands, none is lit before a hand is up.)
        var full := talk.filled(k)
        var chosen := talk.selected == k and (full > 0.0 or not talk.by_hand)
        hud.draw_rect(card, Hud.PAPER if chosen else Color(0.85, 0.85, 0.82, 0.8))
        if full > 0.0:
            var part := Rect2(card.position, Vector2(card.size.x * full, card.size.y))
            hud.draw_rect(part, FILLED)
            hud.draw_rect(Rect2(part.end.x - 3.0, card.position.y, 6.0, card.size.y), Hud.GOLD)
        hud.draw_rect(card, Hud.GOLD if chosen else frame, false, 8.0 if chosen else 3.0)
        var answer := talk.answers[k]
        var text := hud.tr(Hud.STEP_LINES.get(answer, answer))
        hud.draw_laid(
            card.position + Vector2(20, 18),
            text,
            TextFit.ANSWER,
            hud.lay(text, TextFit.ANSWER),
            Hud.INK
        )
        hud.write_fit(
            card.position + Vector2(0, card.size.y + 36),
            left if k == 0 else right,
            TextFit.ELBOW,
            Color.WHITE,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    hud.write_fit(
        rect.position + Vector2(0, 360 + drop),
        keep_up,
        TextFit.TALK_HINT,
        Hud.GOLD,
        HORIZONTAL_ALIGNMENT_CENTER
    )


## The break suggested after a night with the pod: a bigger card, the sun
## rising over a mat, and what to do; its button fills up while a hand is up.
static func _draw_break(hud: Hud, talk: Conversation, rect: Rect2) -> void:
    var laid := hud.lay(talk.line(), TextFit.BREAK)
    var card := Rect2(
        rect.position - Vector2(0.0, 20.0),
        rect.size + Vector2(0.0, 190.0 + laid.height - float(TextFit.BREAK["height"]))
    )
    hud.draw_rect(card, Hud.PAPER)
    hud.draw_rect(card, Color(0.98, 0.7, 0.3), false, 6.0)
    var sun := card.position + Vector2(90.0, 110.0)
    hud.draw_circle(sun, 34.0, Color(0.99, 0.78, 0.3))
    for k in 8:
        var a := k * TAU / 8.0
        hud.draw_line(
            sun + Vector2.from_angle(a) * 42.0,
            sun + Vector2.from_angle(a) * 56.0,
            Color(0.99, 0.78, 0.3),
            5.0
        )
    if talk.speaker_name != "":
        hud.write_fit(
            card.position + Vector2(170, 44),
            talk.speaker_name,
            TextFit.BREAK_SPEAKER,
            Color(0.15, 0.35, 0.6)
        )
    hud.draw_laid(card.position + Vector2(170, 56), talk.line(), TextFit.BREAK, laid, Hud.INK)
    var button := Rect2(
        card.position + Vector2(card.size.x * 0.2, card.size.y - 118.0),
        Vector2(card.size.x * 0.6, 56.0)
    )
    var full := clampf(talk.held / Conversation.HOLD, 0.0, 1.0)
    hud.draw_rect(button, Color.WHITE)
    hud.draw_rect(Rect2(button.position, Vector2(button.size.x * full, button.size.y)), FILLED)
    var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 300.0)
    hud.draw_rect(button, Color(Hud.GOLD, 1.0 if full > 0.0 else pulse), false, 6.0)
    hud.write_fit(
        button.position + Vector2(0, 39.0),
        hud.tr("Swim on"),
        TextFit.BREAK_BUTTON,
        Hud.INK,
        HORIZONTAL_ALIGNMENT_CENTER
    )
    hud.write_fit(
        card.position + Vector2(0, card.size.y - 22.0),
        hud.tr("To swim on, lift a hand and keep it up."),
        TextFit.TALK_HINT,
        Hud.INK,
        HORIZONTAL_ALIGNMENT_CENTER
    )


## A remark in passing, under who makes it: its card as tall as its lines.
static func draw_remark(hud: Hud, world: World) -> void:
    var top := 8.0
    if world.remark_who != "":
        top += 26.0
    var laid := hud.lay(world.remark_text, TextFit.REMARK)
    var rect := Rect2(
        Hud.TALK.position + Vector2(80, 60), Vector2(Hud.TALK.size.x - 160, top + laid.height + 8.0)
    )
    hud.draw_rect(rect, Color(Hud.PAPER, 0.88))
    hud.draw_rect(rect, Hud.INK, false, 3.0)
    if world.remark_who != "":
        hud.write_fit(
            rect.position + Vector2(18, 28),
            world.remark_who,
            TextFit.REMARK_WHO,
            Color(0.15, 0.35, 0.6)
        )
    hud.draw_laid(
        rect.position + Vector2(18, top), world.remark_text, TextFit.REMARK, laid, Hud.INK
    )


## The toasts, at the right under the camera panel, rising and fading; a
## long one on two lines.
static func draw_toasts(hud: Hud, toasts: Array[Dictionary]) -> void:
    var y := Hud.PANEL.end.y + 32.0
    for toast in toasts:
        var age := float(toast["age"])
        var colour: Color = toast["colour"]
        colour.a = clampf(4.0 - age, 0.0, 1.0)
        var text := str(toast["text"])
        var laid := hud.lay(text, TextFit.TOAST, int(26 * float(toast["size"]) ** 0.5))
        hud.draw_laid(
            Vector2(Hud.PANEL.position.x, y - age * 10.0),
            text,
            TextFit.TOAST,
            laid,
            colour,
            HORIZONTAL_ALIGNMENT_RIGHT
        )
        y += laid.height + 4.0
