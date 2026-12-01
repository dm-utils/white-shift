class_name Strings
extends RefCounted
## Dutch and English texts. Small enough to keep in code for the prototype. The table is registered with WhiteText;
## the key "count" (was "swipes") is the one the shared screen reads.

const TEXT := {
	"nl": {
		"levels": ["Makkelijk", "Middel", "Moeilijk"],
		"today": "Dagpuzzel #%d",
		"practice": "Oefenen",
		"daily": "Vandaag",
		"count": "Vegen: %d",
		"par": "Par: %d",
		"undo": "Terug",
		"restart": "Opnieuw",
		"next": "Volgende",
		"solved": "Opgelost in %d vegen (par %d) · %s",
		"perfect": "Precies par!",
		"show_best": "Beste route",
		"share": "Deel uitslag",
		"copied": "Gekopieerd",
		"no_puzzle": "Voor vandaag is er nog geen puzzel. Kies Oefenen.",
		"hint": "Veeg: alles wat die kant op mag, schuift mee. Breng de witte zeilboot naar de havenmond.",
		"rule_more": "Vrachtschepen varen alleen in hun lengte: vooruit of achteruit. Het vlot en de zeilboot gaan alle kanten op. Elke veeg telt, ook als je terugdraait.",
		"share_line": "White Shift #%d · %s vegen (par %s)",
		"unit": "vegen",
		"lang": "EN",
	},
	"en": {
		"levels": ["Easy", "Medium", "Hard"],
		"today": "Daily puzzle #%d",
		"practice": "Practice",
		"daily": "Today",
		"count": "Swipes: %d",
		"par": "Par: %d",
		"undo": "Undo",
		"restart": "Restart",
		"next": "Next",
		"solved": "Solved in %d swipes (par %d) · %s",
		"perfect": "Exactly par!",
		"show_best": "Best route",
		"share": "Share result",
		"copied": "Copied",
		"no_puzzle": "There is no puzzle for today yet. Choose Practice.",
		"hint": "Swipe: everything that may move that way slides along. Get the white sailboat to the harbour mouth.",
		"rule_more": "Cargo ships only sail along their length: forwards or backwards. The raft and the sailboat go every way. Every swipe counts, also when you undo.",
		"share_line": "White Shift #%d · %s swipes (par %s)",
		"unit": "swipes",
		"lang": "NL",
	},
}

static var lang: String: ## kept in WhiteText, which the shared screen reads
	get:
		return WhiteText.lang
	set(value):
		WhiteText.lang = value


static func t(key: String) -> Variant:
	return TEXT[WhiteText.lang][key]


static func clock(ms: int) -> String:
	return WhiteFormat.clock(ms)


## One line for all three puzzles of a day, without the solution. Unsolved levels show as "-".
static func share_line(number: int, swipes: Array, pars: Array) -> String:
	return WhiteFormat.day_line(t("share_line"), number, swipes, pars)
