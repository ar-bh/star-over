# Star Over

Open `project.godot` in Godot 4.7 and press play. The main scene is `scenes/game.tscn`.

## Where things are
- `scenes/world` - the star, lanterns, monsters, thorns, walls, sky and the dark
- `scenes/ui` - home, results, replay, shop and pause screens
- `scripts` - one small script for each of those
- `art` and `audio` - every picture and sound
- `art/ui/theme.tres` - how all the buttons look

## Changing how it plays
Click the node in `scenes/game.tscn` and change its numbers in the Inspector:
- **Star** - dash power, gravity, speed, time to save himself (open `scenes/world/star.tscn`)
- **Tower** - how many monsters and thorns there are, and how tight the gaps get
- **Dark** - how fast it rises (open `scenes/world/dark.tscn`)
- **Game** - slow motion and close calls

## Using your own drawings
Save your picture over the old one with the same name and size. The game picks it up.
- The star is in `art/star`. He always faces right. `dash_0.png` is the first dash drawing.
- `dash_wriggle_0.png` is a second go at the same drawing. The game flips between the two so his lines wobble.
- If a hat floats after you redraw a pose, fix that pose in `scripts/star_poses.gd`.

Font: Caveat Brush, free to use (licence in `fonts`).
