extends WimiL10nConfig
## What the game's texts are (wimi_l10n), and where each one shows, for whoever translates
## it: tools/texts.gd writes that into the template and the translations.

const MENU := "The main menu."
const LIST := "The Controls screen, a list: movement, jump, dash, grab, pause."
const KEYBOARD := "A key, as it is printed on the keyboard. Drawn as a key, on the Controls screen and in the notices."
const PAD := "A PlayStation button, in the same places as the keys."
const NOTICE := "In play, at the top of the screen, for 5 seconds. Short: there is a game going on."
const BUTTONS := " %s is where the keys are drawn, one to three of them side by side."
const ENDING := "The ending screen, over a number."
const HEADING := "The Credits screen, a heading. Under it are names of works and people, which stay as they are."

const WHERE: Dictionary[String, String] = {
	"Start Game": MENU + " Always from the beginning: a run is not saved.",
	"Controls": "The main menu, and the title of the screen it opens: which key does what.",
	"Settings": "The main menu and the pause menu, and the title of the screen it opens.",
	"In Game Timer": MENU + " A switch, on or off: the time of the run shows in play.",
	"Credits": "The main menu, and the title of the screen it opens: who made what.",
	"Main Menu": "A button that goes back to the main menu: under Controls, Credits and the ending, and in the pause menu.",
	"Licences": "The Credits screen, a button, and the title of the screen it opens: the licences of what the game is made with, which stay in English.",
	"Back": "The last row of the settings, of the languages and of the licences.",
	"Music volume": "Settings, before a line with a handle and a percentage.",
	"Effects volume": "Settings, before a line with a handle and a percentage. All sounds but the music.",
	"Fullscreen": "Settings, a switch.",
	"Press a key or click to go fullscreen": "Settings, in a browser only, under the switch: the browser waits for a press.",
	"Language": "Settings, before the name of the language; and the title of the list it opens.",
	"Movement": LIST,
	"Jump": LIST,
	"Dash": LIST + " A very fast rush sideways, also in the air. The same word as in the notices.",
	"Grab/Interact": LIST + " Holds a box, pulls a lever.",
	"Pause": LIST,
	"Arrow Keys": KEYBOARD + " The four together.",
	"KeyPad %s": KEYBOARD + " %s is a number.",
	"Left stick": "Part of a gamepad, on the Controls screen.",
	"D-pad": "Part of a gamepad, on the Controls screen: the cross of four directions.",
	"Space": KEYBOARD,
	"Enter": KEYBOARD,
	"Escape": KEYBOARD,
	"Shift": KEYBOARD,
	"Ctrl": KEYBOARD,
	"Cross": PAD,
	"Circle": PAD,
	"Square": PAD,
	"Paused": "The title of the pause menu.",
	"Continue": "The pause menu: closes it, and the run goes on.",
	"Return to checkpoint": "The pause menu: the player goes back to the last checkpoint.",
	"You got double jump": NOTICE + " The player just took the power to jump again in the air.",
	"Press %s to jump or double jump": NOTICE + BUTTONS,
	"You got dash": NOTICE + " The player just took the power to dash.",
	"Press %s to dash": NOTICE + BUTTONS,
	"Press %s to grab boxes or interact with levers": NOTICE + BUTTONS,
	"New Game+ %d": "The ending screen, from the second time on: which New Game+ this was.",
	"Final time": ENDING + " How long the run took.",
	"Deaths": ENDING,
	"Completion": ENDING + " How much of what there is to find was found, in %.",
	"%s%%": "A percentage: the volumes, and the ending. %% is the sign.",
	"Code and some art": HEADING,
	"Made for Godot Wild Jam #69": "The Credits screen. Godot Wild Jam is an event where games are made in some days.",
	"Music": HEADING,
	"Sounds": HEADING,
	"Art, edited for this game": HEADING,
	"The spiders are drawn after": HEADING + " This one is the drawing that the game's own spiders come from.",
	"Where they come from": HEADING + " This one is the site the sounds and the art are from.",
	"Chinese, Japanese and Korean letters": HEADING + " This one is a font.",
	"Made with Godot Engine (MIT License)": HEADING,
}

func _init() -> void:
	template_path = "res://locale/game.pot"
	skip_files["res://Scenes/debug_room.tscn"] = "a test room no player reaches"
	key_functions["Notice.new"] = [0]
	hidden_functions.append_array(["bind", "get_volume"]) # what they are given here is a bus
