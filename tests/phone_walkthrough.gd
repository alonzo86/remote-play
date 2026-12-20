extends SceneTree
## The first-run walkthrough of the phone app and the RATE row of the phone Settings (issues #513 and #514, REQ-FL-105 to 109):
## three cards, NEXT and SKIP, the flag `walkthrough_seen` (saved on the phone), the HOW TO PLAY row, the Play Store address,
## the strings in both languages, and the layout at the phone size in English and Hebrew.
## Run by tests/run_all.sh: godot --headless --path . --script tests/phone_walkthrough.gd -- --role=controller

const About = preload("res://scripts/core/about.gd")
const Lang = preload("res://scripts/core/lang.gd")

const PATH := "user://test_phone_walkthrough.cfg"
const KEYS := ["walkthrough.title_1", "walkthrough.text_1", "walkthrough.title_2", "walkthrough.text_2", "walkthrough.title_3",
		"walkthrough.text_3", "walkthrough.next", "walkthrough.done", "walkthrough.skip", "settings.how_to_play", "settings.rate"]

var _checks := 0
var _fails := 0
var _app: Node


func _check(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	if not preload("res://tests/import_guard.gd").ok():
		quit(1)
		return
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await _frames(3)
	_app = root.get_node("App")
	var old_seen: bool = _app.settings.walkthrough_seen
	var old_lang: String = Lang.current()
	_strings()
	_flag_file()
	await _cards()
	await _settings_rows()
	await _layout()
	_play_address()
	Lang.set_language(old_lang)
	_app.settings.walkthrough_seen = old_seen
	_app.save_settings()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


## The cards go to the current screen of the app and the test finds its buttons by name.
func _open(from_settings := false) -> Control:
	_app.go(_app.ControllerWalkthrough, {"from_settings": from_settings})
	return _app.current_screen()


func _press(screen: Control, button: String) -> void:
	(screen.find_child(button, true, false) as Button).pressed.emit()


func _strings() -> void:
	print("strings: both languages, a place")
	var rows := {}
	var csv := FileAccess.get_file_as_string("res://assets/lang/strings.csv")
	for r in Lang.parse_csv(csv):
		rows[String(r[0])] = r
	for k in KEYS:
		var r: Array = rows.get(k, [])
		_check(r.size() >= 4 and String(r[1]) != "" and String(r[2]) != "" and String(r[3]) != "",
				"%s has the English, the Hebrew and the place" % k)
	_check(String(rows["walkthrough.title_1"][1]) == "JOIN THE TV" and String(rows["walkthrough.skip"][2]) == "דילוג",
			"the rows have the agreed words")


## The flag is a setting of the phone: false by default, kept in the settings file, true again after a load.
func _flag_file() -> void:
	print("the flag walkthrough_seen")
	_check(_app.settings.has("walkthrough_seen"), "REQ-FL-105: the phone settings have the flag")
	_app.settings.walkthrough_seen = false
	var due_first: bool = _app._walkthrough_due(false)
	_app.settings.walkthrough_seen = true
	_check(due_first and not _app._walkthrough_due(false), "the walkthrough is due until the flag is set, then never again")
	_app.settings.walkthrough_seen = false
	_check(not _app._walkthrough_due(true), "a headless run never shows it (the suites start the phone app)")
	_app.go(_app.ControllerConnect)
	_app._show_walkthrough_first(false)
	_check(_app.current_screen().get_script() == _app.ControllerWalkthrough, "REQ-FL-105: the first start opens the cards")
	_app._on_client_state(_app.client.State.IDLE)
	_check(_app.current_screen().get_script() == _app.ControllerWalkthrough, "a lost or failed connection does not close the cards")
	_app.settings.walkthrough_seen = true
	_app.go(_app.ControllerConnect)
	_app._show_walkthrough_first(false)
	_check(_app.current_screen().get_script() == _app.ControllerConnect, "after the flag is set the start does not open the cards")
	_app.settings.walkthrough_seen = false
	_app.settings.walkthrough_seen = true
	_app.save_settings(PATH)
	_app.settings.walkthrough_seen = false
	_app._load_settings(PATH)
	_check(_app.settings.walkthrough_seen == true, "a saved flag loads as true")
	_app.settings.walkthrough_seen = false
	_app.save_settings(PATH)
	_app.settings.walkthrough_seen = true
	_app._load_settings(PATH)
	_check(_app.settings.walkthrough_seen == false, "a saved false loads as false (the cards show at the first start)")


func _cards() -> void:
	print("the three cards")
	Lang.set_language("en")
	_app.client.leave()   # No TV is joined (a saved TV of this computer would send the phone to the waiting screen).
	_app.settings.walkthrough_seen = false
	var s := _open()
	await _frames(2)
	var texts := []
	for i in 3:
		_check(s.page == i, "card %d shows" % (i + 1))
		_check(s.find_child("SkipButton", true, false) != null, "card %d has SKIP" % (i + 1))
		var next := s.find_child("NextButton", true, false) as Button
		texts.append([s._title.text, s._text.text, next.text])
		if i < 2:
			_press(s, "NextButton")
	_check(texts[0][0] != texts[1][0] and texts[1][0] != texts[2][0], "REQ-FL-106: each card has its own title")
	_check(texts[0][2] == "walkthrough.next" and texts[1][2] == "walkthrough.next" and texts[2][2] == "walkthrough.done",
			"NEXT on cards 1 and 2, DONE on card 3")
	_check(not _app.settings.walkthrough_seen, "the flag is not set before the last card ends")
	_press(s, "NextButton")   # DONE
	await _frames(2)
	_check(_app.settings.walkthrough_seen == true, "REQ-FL-107: DONE sets the flag")
	_check(_app.current_screen().get_script() == _app.ControllerConnect, "DONE goes to the Connect screen (no TV is joined)")
	var saved := ConfigFile.new()
	saved.load(_app.SETTINGS_FILE)
	_check(bool(saved.get_value("settings", "walkthrough_seen", false)), "DONE writes the flag to the settings file")

	_app.settings.walkthrough_seen = false
	s = _open()
	_press(s, "SkipButton")
	await _frames(2)
	_check(_app.settings.walkthrough_seen == true and _app.current_screen().get_script() == _app.ControllerConnect,
			"SKIP on card 1 sets the flag and goes to the Connect screen")
	_app.settings.walkthrough_seen = false
	s = _open()
	_press(s, "NextButton")
	_press(s, "SkipButton")
	_check(_app.settings.walkthrough_seen == true, "SKIP on card 2 sets the flag")
	_app.settings.walkthrough_seen = false
	s = _open()
	s.on_back()
	await _frames(2)
	_check(_app.settings.walkthrough_seen == true, "the Back key skips")
	_app.client._set_state(_app.client.State.CONNECTED)
	_app.settings.walkthrough_seen = false
	s = _open()
	_press(s, "SkipButton")
	await _frames(2)
	_check(_app.current_screen().get_script() == _app.ControllerWait, "SKIP with a TV joined goes to the waiting screen")
	_app.client.phase = "menu"
	s = _open()
	_app._show_phone_screen()
	_check(_app.current_screen() == s, "REQ-FL-108: while the TV is in a menu the cards stay open")
	_app.client.phase = "playing"
	_app._show_phone_screen()
	await _frames(2)
	_check(_app.current_screen().get_script() == _app.ControllerPad, "REQ-FL-108: a game replaces the cards with the pad")
	_app.client.phase = "connect"
	_app.client.leave()
	s = _open()
	for b in ["NextButton", "SkipButton"]:
		var btn := s.find_child(b, true, false) as Button
		_check(btn.focus_mode == Control.FOCUS_NONE and btn.custom_minimum_size.y >= 96,
				"%s takes no focus and is a big touch target (REQ-FL-86)" % b)


func _settings_rows() -> void:
	print("Settings: HOW TO PLAY and RATE")
	var calls: Array = []
	var cs: GDScript = _app.ControllerSettings
	cs.open_url_call = func(url: String) -> void: calls.append(url)
	_app.go(cs)
	await _frames(2)
	var s: Control = _app.current_screen()
	_check(s.find_child("RateButton", true, false) != null, "Settings has the RATE row on Android")
	for b in ["RateButton", "HowToPlayButton"]:
		var btn := s.find_child(b, true, false) as Button
		_check(btn.focus_mode == Control.FOCUS_NONE and btn.size.y >= 96 and btn.size.x >= 300,
				"%s takes no focus and is a big touch target (%s)" % [b, str(btn.size)])
	_press(s, "RateButton")
	_check(calls == [About.PLAY_URL], "REQ-FL-109: RATE opens the Google Play page of the phone app, once (got %s)" % str(calls))
	_check(About.PLAY_URL.begins_with("https://play.google.com/store/apps/details?id=io.github.alonzo86.sababi.controller"),
			"the address is the page of the phone app")
	_press(s, "HowToPlayButton")
	await _frames(2)
	var w: Control = _app.current_screen()
	_check(w.get_script() == _app.ControllerWalkthrough and w.page == 0 and w.from_settings,
			"HOW TO PLAY shows the cards again, from card 1")
	_app.settings.walkthrough_seen = true
	_press(w, "SkipButton")
	await _frames(2)
	_check(_app.current_screen().get_script() == cs, "SKIP in the cards that Settings opened goes back to Settings")
	_check(calls.size() == 1, "no store page opens by the cards")
	var ios: Control = cs.new()
	ios.os_name = "iOS"
	_app.add_child(ios)
	await _frames(2)
	_check(ios.find_child("RateButton", true, false) == null and ios.find_child("HowToPlayButton", true, false) != null,
			"an iPhone has no RATE row (the page is Google Play) and keeps HOW TO PLAY")
	ios.queue_free()
	cs.open_url_call = Callable()


## The cards and the Settings screen fit the phone window (1080 x 1920) in English and in Hebrew.
func _layout() -> void:
	print("layout in English and Hebrew")
	for code in ["en", "he"]:
		Lang.set_language(code)
		await _frames(2)
		var s := _open()
		await _frames(2)
		for i in 3:
			var box := s.find_child("NextButton", true, false).get_parent() as Container
			_check(box.get_combined_minimum_size().y <= 1920 - 120 and box.get_combined_minimum_size().x <= 1080 - 80,
					"[%s] card %d fits the phone window (%s)" % [code, i + 1, str(box.get_combined_minimum_size())])
			_check(s._title.text != "" and s._text.text != "", "[%s] card %d has a title and a text" % [code, i + 1])
			if i < 2:
				_press(s, "NextButton")
		_app.go(_app.ControllerSettings)
		await _frames(2)
		var set_box := _app.current_screen().find_child("HowToPlayButton", true, false).get_parent() as Container
		_check(set_box.get_combined_minimum_size().y <= 1920 - 120,
				"[%s] Settings with the two new rows fits the phone window (%s)" % [code, str(set_box.get_combined_minimum_size())])
	Lang.set_language("en")


## The address in the code is the `play` address of the website: one value, not two.
func _play_address() -> void:
	var stores := FileAccess.get_file_as_string("res://site/stores.js")
	_check(stores.contains('play: "%s"' % About.PLAY_URL), "About.PLAY_URL is the `play` address of site/stores.js")
