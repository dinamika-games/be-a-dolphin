class_name AddressedTranslation
extends Translation

## A translation which picks the forms for the players (Grammar.address): it
## looks a message up in the translation of the .po file and replaces every
## [code]{you|...}[/code], [code]{mira|...}[/code] and [code]{niko|...}[/code]
## choice in it, so that "došao" turns into "došla" for a girl dolphin in every
## text of the game, wherever it is shown (Languages wraps every .po in one).

## The translation of the .po file.
var inner: Translation


func _init(the_inner: Translation = null) -> void:
    inner = the_inner
    if inner != null:
        locale = inner.locale


func _get_message(src_message: StringName, context: StringName) -> StringName:
    var text := String(inner.get_message(src_message, context))
    return StringName(Grammar.address(text)) if text != "" else &""


func _get_plural_message(
    src_message: StringName, src_plural_message: StringName, n: int, context: StringName
) -> StringName:
    var text := String(inner.get_plural_message(src_message, src_plural_message, n, context))
    return StringName(Grammar.address(text)) if text != "" else &""
