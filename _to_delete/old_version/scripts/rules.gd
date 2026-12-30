class_name Rules
## Sizes and small sums that several scripts share.

const WIDTH := 400.0    ## The tower is always this wide
const WALL := 26.0      ## How far each wall sticks in
const METRE := 40.0     ## Pixels in one metre
const RADIUS := 17.0    ## How big the star is when he bumps into things
const PATCH := 170.0    ## Height of one patch of wet ink
const INK := Color("1b1036")
const PARTY: Array[Color] = [Color("ff6fae"), Color("ffdf6e"), Color("5fd0ff"), Color("8df0a0"), Color("ff8f7a"), Color("c9a2ff")]


## A fixed "random" number from 0 to 1. The same n always gives the same answer.
static func fixed_random(n: float) -> float:
	return fposmod(sin(n * 127.1 + 3.7) * 43758.5, 1.0)


## 0 at the bottom, 1 when the game is as hard as it gets.
static func difficulty(metres: float) -> float:
	return clampf(metres / 300.0, 0.0, 1.0)


## Is this bit of wall covered in wet ink? side: 0 is left, 1 is right.
static func is_inky(side: int, y: float) -> bool:
	var patch := floorf(y / PATCH)
	var metres := -(patch * PATCH + 5.0) / METRE
	return metres > 18.0 and fixed_random(patch * 2.0 + side * 77.7) < clampf((metres - 10.0) / 160.0, 0.0, 0.8)


## Height in metres of constellation number n: 40, 110, 200, then every 100.
static func constellation_height(n: int) -> float:
	return [40.0, 110.0, 200.0][n] if n < 3 else 200.0 + 100.0 * (n - 2)


static func height_to_y(metres: float) -> float:
	return -metres * METRE - 26.0
