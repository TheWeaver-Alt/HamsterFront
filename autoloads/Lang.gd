extends Node
## Languages (ADR-0005): English, which is the source text in the code, and Lithuanian.
##
## Every string the game draws goes through PixelArt.draw_text / text_width, which call Lang.t(). The Lithuanian
## tables are keyed by the ENGLISH text exactly as it appears in the code, so call sites keep their English and a
## missing translation shows the English instead of breaking anything. Strings built with `%` are matched by shape:
## the key "NEED %d SEEDS" also translates "NEED 35 SEEDS" (the table's "%s" slots are translated too). Text that
## the game wraps into lines (barks, card text, tips) is translated before wrapping (see BarkBubble, CardDraftUI,
## MathQuiz and TitleScreen).
##
## The tables are scripts/core/lang/LangLt.gd (upper-case text: the pixel font has capitals only; it has the nine
## Lithuanian letters, see PixelArt.EXTRA_GLYPHS). The chosen language is kept in user://settings.cfg.

signal changed(code: String)

const LANGS := ["en", "lt"]
## What each language is called in itself (shown on the title screen's switch).
const NAMES := {"en": "ENGLISH", "lt": "LIETUVIŲ"}
const SETTINGS_PATH := "user://settings.cfg"
const LtTable := preload("res://scripts/core/lang/LangLt.gd")

var code := "en"
## Tests turn this on: every string drawn in Lithuanian that has no translation is remembered in `missing`.
var track_missing := false
var missing: Dictionary = {}

var _exact: Dictionary = {}          # English text -> Lithuanian
var _exact_upper: Dictionary = {}    # the same, keyed by the upper-cased English (callers upper-case barks)
var _patterns: Array = []            # {rx: RegEx, lt_parts: Array, order: Array}
var _by_prefix: Dictionary = {}      # first word of a pattern's literal start -> Array of patterns
var _loose: Array = []               # patterns that start with a slot
var _cache: Dictionary = {}
const SLOT := "%[0-9.]*[dsf]"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build(LtTable.TABLE)
	_load_settings()


## English first, then the others, in the order of LANGS.
func next_code() -> String:
	return LANGS[(LANGS.find(code) + 1) % LANGS.size()]


func set_language(new_code: String, save: bool = true) -> void:
	if not LANGS.has(new_code) or new_code == code:
		return
	code = new_code
	_cache.clear()
	if save:
		_save_settings()
	changed.emit(code)


func toggle() -> void:
	set_language(next_code())


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := String(cfg.get_value("game", "language", ""))
		if LANGS.has(saved):
			code = saved
			return
	# first run: follow the computer's language
	if OS.get_locale_language() == "lt":
		code = "lt"


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("game", "language", code)
	cfg.save(SETTINGS_PATH)


## Compiles the table: exact strings, and one regular expression per key that has `%` slots.
func _build(table: Dictionary) -> void:
	_exact.clear()
	_exact_upper.clear()
	_patterns.clear()
	_by_prefix.clear()
	_loose.clear()
	var slot_rx := RegEx.create_from_string(SLOT)
	for key in table.keys():
		var lt: String = table[key]
		_exact[key] = lt
		_exact_upper[(key as String).to_upper()] = lt
		var found := slot_rx.search_all(key)
		if found.is_empty():
			continue
		# a regex that matches the formatted English; each slot becomes a capture group
		var rx_src := "^"
		var at := 0
		var kinds: Array = []
		for m in found:
			rx_src += _escape(key.substr(at, m.get_start() - at))
			var kind := m.get_string().right(1)
			kinds.append(kind)
			rx_src += "(.*?)" if kind == "s" else ("([0-9]+)" if m.get_string().begins_with("%0") else "(-?[0-9.]+)")
			at = m.get_end()
		rx_src += _escape(key.substr(at)) + "$"
		var rx := RegEx.create_from_string(rx_src)
		if rx == null or not rx.is_valid():
			continue
		# the Lithuanian text split around its slots, to be filled with the captures in order
		var lt_parts: Array = []
		var lt_at := 0
		var lt_found := slot_rx.search_all(lt)
		for m2 in lt_found:
			lt_parts.append(lt.substr(lt_at, m2.get_start() - lt_at))
			lt_at = m2.get_end()
		lt_parts.append(lt.substr(lt_at))
		var pat := {"rx": rx, "parts": lt_parts, "kinds": kinds, "key": key}
		_patterns.append(pat)
		var lead := _lead_word(key, found[0].get_start())
		if lead == "":
			_loose.append(pat)
		else:
			if not _by_prefix.has(lead):
				_by_prefix[lead] = []
			(_by_prefix[lead] as Array).append(pat)


static func _escape(s: String) -> String:
	var out := ""
	for ch in s:
		if "\\^$.|?*+()[]{}".contains(ch):
			out += "\\"
		out += ch
	return out


## The first run of characters of a pattern's literal start (up to its first space or slot), "" when it starts with a slot.
static func _lead_word(key: String, first_slot: int) -> String:
	var lit := key.substr(0, first_slot)
	if lit == "":
		return ""
	var sp := lit.find(" ")
	return lit if sp < 0 else lit.substr(0, sp)


## The text to draw for `s`. English returns it untouched.
func t(s: String) -> String:
	if code == "en" or s.length() < 2:
		return s
	var hit = _cache.get(s)
	if hit != null:
		return hit
	var out := _translate(s)
	if _cache.size() > 4000:
		_cache.clear()
	_cache[s] = out
	return out


func _translate(s: String) -> String:
	if _exact.has(s):
		return _exact[s]
	var up := s.to_upper()
	if _exact_upper.has(up):
		return _exact_upper[up]
	# a pattern's lead is the literal text before its first slot up to a space ("NEED" in "NEED %d SEEDS", "+" in
	# "+%d WAVE BONUS"), so try every prefix of the string
	for n in range(mini(s.length(), 12), 0, -1):
		var lead := s.substr(0, n)
		if _by_prefix.has(lead):
			for p in _by_prefix[lead]:
				var out := _apply(p, s)
				if out != "":
					return out
	for p in _loose:
		var out2 := _apply(p, s)
		if out2 != "":
			return out2
	if track_missing and _looks_like_text(s):
		missing[s] = true
	return s


func _apply(p: Dictionary, s: String) -> String:
	var m: RegExMatch = (p["rx"] as RegEx).search(s)
	if m == null:
		return ""
	var parts: Array = p["parts"]
	var kinds: Array = p["kinds"]
	var out := String(parts[0])
	for i in kinds.size():
		var cap := m.get_string(i + 1)
		out += (t(cap) if kinds[i] == "s" else cap)
		if i + 1 < parts.size():
			out += String(parts[i + 1])
	return out


## True when `s` has English words in it. Pilot tags (P1), the ships' names, key glyphs in brackets and numbers are
## the same in every language.
static func _looks_like_text(s: String) -> bool:
	var rest := s
	for name in ["BRAWLER-01", "WHEELER-X", "HOWITZER-9", "WHIRLYBIRD-Z", "HAMSTERFRONT"]:
		rest = rest.replace(name, "")
	for rx_src in ["\\[[^\\]]{0,8}\\]", "\\([A-Z]\\)", "\\bP[12]\\b", "\\bX[0-9]+\\b", "%[0-9.]*[dsf]"]:
		rest = RegEx.create_from_string(rx_src).sub(rest, "", true)
	for ch in rest:
		if ch.unicode_at(0) >= 65 and ch.unicode_at(0) <= 90:
			return true
	return false
