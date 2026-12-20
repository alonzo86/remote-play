extends Control
## Phone Settings screen (REQ-FL-66, 62): the HAPTICS switch and the language of the phone, as touch controls, the HOW TO PLAY row
## that shows the walkthrough again (REQ-FL-107) and the RATE row that opens the Play Store page of the app (REQ-FL-109). It is
## reached from the Connect and the waiting screens, so a player changes it between games. Back returns to the screen before.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const UiKit = preload("res://scripts/ui/ui_kit.gd")
const Haptics = preload("res://scripts/game/haptics.gd")
const Lang = preload("res://scripts/core/lang.gd")
const ChoiceRow = preload("res://scripts/ui/choice_row.gd")
const SwitchIcon = preload("res://scripts/ui/switch_icon.gd")
const About = preload("res://scripts/core/about.gd")

## A test replaces the call that opens the store page (a Callable that takes the address) and records it. Empty: `OS.shell_open`.
static var open_url_call := Callable()

const ROW_H := 120   # A touch target: a finger hits the whole row.
const LINK_H := 96   # The HOW TO PLAY and RATE buttons (REQ-FL-109 asks 96 px or more).

var _haptics: Button
var _haptics_state: Label
var _haptics_switch: Control
var _language: Control
var os_name := OS.get_name()   # A test sets it to "iOS": the RATE row opens Google Play, so an iPhone does not show it.


func _ready() -> void:
	var m := UiKit.margin(self, 40, 60, 40, 60)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	m.add_child(box)
	var title := UiKit.title("common.settings", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	# Touch controls (REQ-FL-66): HAPTICS is a switch (a tap anywhere on the row turns it on or off) and LANGUAGE is a
	# `< ENGLISH >` row whose enabled arrow a tap steps.
	_build_haptics(box)
	_build_language(box)
	_build_links(box)
	var help := UiKit.label("settings.phone_vibrates_games_when", UiTheme.SIZE_BODY,
			UiTheme.TEXT_DESC)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(help)
	box.add_child(UiKit.spacer(24))
	var back := UiKit.box_button("common.back", on_back, UiTheme.SIZE_ITEM)
	back.custom_minimum_size = Vector2(440, 96)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)


## The switch row: the name at the start, then the ON or OFF word and the pixel switch at the end. A tap anywhere on the row turns
## it on or off.
func _build_haptics(box: Control) -> void:
	_haptics = UiKit.box_button("", _on_haptics)
	_haptics.custom_minimum_size = Vector2(0, ROW_H)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 24)
	_haptics.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 32)
	var name_l := UiKit.label("settings.haptics_row", UiTheme.SIZE_ITEM)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(name_l)
	_haptics_state = UiKit.label("", UiTheme.SIZE_ITEM)
	_haptics_state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_haptics_state)
	_haptics_switch = SwitchIcon.new()
	_haptics_switch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_haptics_switch)
	box.add_child(_haptics)
	_show_haptics()


func _show_haptics() -> void:
	var on := bool(App.settings.haptics)
	_haptics_state.text = "common.on" if on else "common.off"
	_haptics_state.add_theme_color_override("font_color", UiTheme.OK if on else UiTheme.TEXT_INFO)
	_haptics_switch.on = on


## The language choice: a row like the game settings of the TV, `LANGUAGE  < ENGLISH >`. A tap on an enabled arrow (or the key)
## steps to the other language at once (REQ-FL-62).
func _build_language(box: Control) -> void:
	var names: Array = Lang.CODES.map(func(c): return String(Lang.NAMES[c]))   # Each name is in its own language.
	_language = ChoiceRow.new()
	_language.row = {"label": "settings.language", "values": Lang.CODES.duplicate(), "titles": names}
	_language.value = Lang.current()
	_language.focus_mode = Control.FOCUS_NONE   # A phone has a touch screen: no button takes the focus (REQ-FL-86).
	_language.changed.connect(_on_language)
	box.add_child(_language)


## HOW TO PLAY and RATE side by side on one row (so the screen stays inside a phone held across, REQ-FL-68). Each button is 96 px
## high and half of the width. An iPhone has no RATE (the page is Google Play), so HOW TO PLAY has the whole row.
func _build_links(box: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	row.add_child(_link_button("settings.how_to_play", "HowToPlayButton", on_how_to_play))
	if os_name != "iOS":
		row.add_child(_link_button("settings.rate", "RateButton", on_rate))


func _link_button(key: String, node_name: String, cb: Callable) -> Button:
	var b := UiKit.box_button(key, cb, UiTheme.SIZE_BODY)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, LINK_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## HOW TO PLAY shows the three cards of the first start again (REQ-FL-107).
func on_how_to_play() -> void:
	App.go(App.ControllerWalkthrough, {"from_settings": true})


## RATE opens the Google Play page of the phone app in the store app or the browser (REQ-FL-109). Nothing is sent from the app.
func on_rate() -> void:
	if open_url_call.is_valid():
		open_url_call.call(About.PLAY_URL)
	else:
		OS.shell_open(About.PLAY_URL)


func _on_haptics() -> void:
	App.settings.haptics = not bool(App.settings.haptics)
	App.save_settings()
	_show_haptics()
	if App.settings.haptics:
		Haptics.vibrate(40)   # The sample, so the player feels that it is on.


## Switches this phone between English and Hebrew at once and saves the choice (REQ-FL-62). The TV is not told and is not changed.
func _on_language(code: String) -> void:
	App.set_language(code)
	_language.set_value(code)   # Written again in the new language.


## Back goes to the screen that the phone has now: the Connect screen before a TV is joined, the waiting screen after.
func on_back() -> void:
	App.leave_profile_screens()
