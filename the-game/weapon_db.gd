extends RefCounted
## 武器の定義置き場。武器を増やすときはここに関数を足す。

const WeaponData = preload("res://weapon_data.gd")

# 木製棍棒のドット絵（16x16）  .=透明 d=縁 b=木 l=ハイライト
const CLUB_PIXELS := [
	"................",
	"..........ddd...",
	".........dlbbd..",
	"........dlbbbbd.",
	"........dlbbbbd.",
	".......dbbbbbd..",
	".......ddbbbdd..",
	"......dbbdddd...",
	".....dbbd.......",
	"....dbbd........",
	"...dbbd.........",
	"..dbbd..........",
	".dbbd...........",
	".dbd............",
	"..d.............",
	"................",
]
const CLUB_PALETTE := {
	"d": Color("4a2c14"),
	"b": Color("8b5a2b"),
	"l": Color("b98a52"),
}


static func make_icon(pixels: Array, palette: Dictionary) -> ImageTexture:
	var h := pixels.size()
	var w: int = pixels[0].length()
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			var ch: String = pixels[y][x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return ImageTexture.create_from_image(img)


static func wooden_club() -> WeaponData:
	var w := WeaponData.new()
	w.id = &"wooden_club"
	w.display_name = "木製の棍棒"
	w.attack_power = 2
	w.cooldown = 1.0
	w.attack_range_tiles = 1.5
	w.weight = 4.0
	w.icon = make_icon(CLUB_PIXELS, CLUB_PALETTE)
	return w
