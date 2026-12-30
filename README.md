# Cozy Cat Cafe

A cozy pixel-art cat cafe for phone and computer, made with Godot 4.7 and GDScript.

- [DESIGN.md](DESIGN.md): the full design. [CONTENT.md](CONTENT.md): every planned cat, recipe, guest and piece.
- `build/web/`: the ready-to-play web version. Render publishes this folder as it is.

## Put it online with Render
1. Go to <https://dashboard.render.com>, choose **New > Static Site**, and connect this GitHub repository.
2. Pick the branch that holds the game.
3. Leave **Build Command** empty and set **Publish Directory** to `build/web`.
4. Choose **Create Static Site**. Every later push to that branch updates the game.

## How to play
Tap or click to walk and use things; hold to keep walking. Arrow keys or WASD also work.
Sweep, tap the sign to open, tap a guest with **!**, tap the right station, collect the item, tap the guest. Tap the sign again to close.
The game saves by itself in the browser it is played in.

## Where things live
| Path | What |
| --- | --- |
| `data/tuning.json` | Every price, timing and rate |
| `data/*.json` | Recipes, ingredients, furniture, cats, guests |
| `scripts/cafe.gd` | All game rules and state. Every player action goes through `dispatch()` |
| `scripts/world.gd`, `hud.gd`, `main.gd` | Drawing and taps; panels; wiring and saves |
| `tools/make_art.py`, `make_audio.py` | Generate the original art and sound |

## Work on it
Open the folder in Godot 4.7 (with web export templates installed).
Test the rules: `godot --headless res://tests/bot.tscn`
Rebuild the web version: `godot --headless --export-release Web build/web/index.html`

The font is Jersey 15 (SIL Open Font License, in `assets/fonts/OFL.txt`).
