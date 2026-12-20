extends Control
## The first-run walkthrough of the phone app (issue #513, REQ-FL-105 to 108): three short cards that show once, at the first
## start. Card 1 joins the TV (scan the code or type the room code), card 2 makes a player (a name and a picture, or a guest),
## card 3 plays (tilt or point the phone). Every card has NEXT (DONE on the last card) and SKIP. DONE, SKIP and the Back key
## set the flag `walkthrough_seen` of the phone settings (nothing leaves the phone). The Settings row HOW TO PLAY opens the
## cards again (`from_settings`). The look is the one of the other phone screens: touch only, no focus (REQ-FL-86).

const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const UiKit = preload("res://scripts/ui/ui_kit.gd")

const COUNT := 3
## The key of the title and of the text of each card.
const TITLES := ["walkthrough.title_1", "walkthrough.title_2", "walkthrough.title_3"]
const TEXTS := ["walkthrough.text_1", "walkthrough.text_2", "walkthrough.text_3"]
const BUTTON_H := 120   # A touch target: a finger hits the whole button.

## True when the cards were opened from the phone Settings: finishing goes back there, not to the Connect or waiting screen.
var from_settings := false
var page := 0

var _icon: Control
var _title: Label
var _text: Label
var _dots: Control
var _next: Button
var _skip: Button


## The picture of a card, drawn in code (REQ-P6: no image file). Card 0 is a TV with a code, card 1 a face, card 2 a tilted phone.
class Icon extends Control:
	var page := 0

	func _draw() -> void:
		var u := minf(size.y, 280.0) / 280.0
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		match page:
			0:
				draw_style_box(UiTheme.line_box(UiTheme.TEXT, UiTheme.BG, int(8.0 * u)),
						Rect2(c + Vector2(-130, -90) * u, Vector2(260, 160) * u))
				draw_rect(Rect2(c + Vector2(-40, 70) * u, Vector2(80, 14) * u), UiTheme.TEXT)
				for gx in 4:   # A small checker: a code.
					for gy in 4:
						if (gx + gy) % 2 == 0 or (gx == 0 and gy == 0):
							draw_rect(Rect2(c + Vector2(-48 + gx * 24, -60 + gy * 24) * u, Vector2(24, 24) * u), UiTheme.ACCENT)
			1:
				draw_rect(Rect2(c + Vector2(-80, -100) * u, Vector2(160, 160) * u), UiTheme.ACCENT)
				draw_rect(Rect2(c + Vector2(-48, -56) * u, Vector2(24, 32) * u), UiTheme.BG)
				draw_rect(Rect2(c + Vector2(24, -56) * u, Vector2(24, 32) * u), UiTheme.BG)
				draw_rect(Rect2(c + Vector2(-48, 8) * u, Vector2(96, 16) * u), UiTheme.BG)
			_:
				draw_set_transform(c, deg_to_rad(-20.0), Vector2.ONE)
				draw_style_box(UiTheme.line_box(UiTheme.TEXT, UiTheme.BG, int(8.0 * u)),
						Rect2(Vector2(-55, -105) * u, Vector2(110, 200) * u))
				draw_circle(Vector2(0, 68) * u, 8.0 * u, UiTheme.TEXT)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_arc(c + Vector2(0, 0), 130.0 * u, deg_to_rad(-45), deg_to_rad(-10), 12, UiTheme.ACCENT, 8.0 * u)
				draw_arc(c + Vector2(0, 0), 130.0 * u, deg_to_rad(190), deg_to_rad(225), 12, UiTheme.ACCENT, 8.0 * u)


## The row of three squares under the text: the card that shows is yellow, the others are dim.
class Dots extends Control:
	var page := 0

	func _draw() -> void:
		var s := 24.0
		var gap := 24.0
		var total := COUNT * s + (COUNT - 1) * gap
		var x0 := (size.x - total) * 0.5
		for i in COUNT:
			draw_rect(Rect2(x0 + i * (s + gap), (size.y - s) * 0.5, s, s), UiTheme.ACCENT if i == page else UiTheme.TEXT_DIM)


func _ready() -> void:
	var m := UiKit.margin(self, 40, 60, 40, 60)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 36)
	m.add_child(box)
	_icon = Icon.new()
	_icon.custom_minimum_size = Vector2(0, 300)
	box.add_child(_icon)
	_title = UiKit.title("", 56)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(_title)
	_text = UiKit.label("", UiTheme.SIZE_ITEM, UiTheme.TEXT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(_text)
	_dots = Dots.new()
	_dots.custom_minimum_size = Vector2(0, 40)
	box.add_child(_dots)
	box.add_child(UiKit.spacer(40))
	_next = UiKit.box_button("walkthrough.next", next, UiTheme.SIZE_ITEM)
	_next.name = "NextButton"
	_next.custom_minimum_size = Vector2(0, BUTTON_H)
	box.add_child(_next)
	_skip = UiKit.box_button("walkthrough.skip", skip, UiTheme.SIZE_ITEM)
	_skip.name = "SkipButton"
	_skip.custom_minimum_size = Vector2(0, BUTTON_H)
	box.add_child(_skip)
	_show()


## Shows the card `page`: its picture, title and text, the dots, and DONE in place of NEXT on the last card.
func _show() -> void:
	_icon.page = page
	_icon.queue_redraw()
	_title.text = TITLES[page]
	_text.text = TEXTS[page]
	_dots.page = page
	_dots.queue_redraw()
	_next.text = "walkthrough.done" if page == COUNT - 1 else "walkthrough.next"


## NEXT goes to the next card; on the last card (DONE) it ends the walkthrough.
func next() -> void:
	if page < COUNT - 1:
		page += 1
		_show()
	else:
		_finish()


func skip() -> void:
	_finish()


## The Back key skips (the same as SKIP).
func on_back() -> void:
	skip()


## Sets the flag, so the cards do not show again at the start, and leaves: back to Settings when they came from there, else to the
## screen the phone has now (Connect before a TV is joined, the waiting screen after).
func _finish() -> void:
	App.settings.walkthrough_seen = true
	App.save_settings()
	if from_settings:
		App.go(App.ControllerSettings)
	else:
		App.leave_profile_screens()
