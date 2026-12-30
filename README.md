# Star Over

Open `project.godot` in Godot 4.7 and press play. The main scene is `scenes/game.tscn`.

## Where things are
- `scenes/world` - the star, lanterns, monsters, thorns, walls, sky and the dark
- `scenes/ui` - home, collection, settings (also the pause menu), results and replay screens
- `scripts` - one small script for each of those
- `art` and `audio` - every picture and sound
- `art/ui/theme.tres` - how all the buttons look

## Changing how it plays
Click the node in `scenes/game.tscn` and change its numbers in the Inspector:
- **Star** - dash power, gravity, speed, time to save himself (open `scenes/world/star.tscn`)
- **Tower** - how many monsters and thorns there are, how tight the gaps get, and how often there is something to find
- **Dark** - how fast it rises (open `scenes/world/dark.tscn`)
- **Game** - slow motion and close calls

## Things to find
The list is at the top of `scripts/save.gd`. Each one has a name and how high up it hides. Add a line and a picture in `art/items` to make a new one.

## Using your own drawings
Draw on the drawing sheets, or save a picture over the old one with the same name and size.
- The star is in `art/star`. He always faces right.
- `dash_wriggle_0.png` is a second copy of `dash_0.png`. The game flips between them so his lines wobble.
- If a hat floats after you redraw a pose, fix that pose in `scripts/star_poses.gd`.

## Changing the sounds
Every sound is in `audio`. Save your own over it with the same name.
- `launch_1`, `launch_2` and `launch_3` are picked at random. `wall`, `crash`, `angry`, `tap` and `firework` work the same way.
- `audio/song` is Twinkle Twinkle cut into 42 pieces, one for each lantern.

Sounds: real recordings from the Versilian Community Sample Library, free for anything (CC0).
Font: Caveat Brush, free to use (licence in `fonts`).
