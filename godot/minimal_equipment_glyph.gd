extends Control
## Small vector-only equipment silhouettes; no source art or textures are altered.
var slot: String = ""
const TINT := Color("#be9876")
const DIM := Color("#a98161")

func _shape(points: Array[Vector2], fill: Color = TINT) -> void:
	draw_colored_polygon(PackedVector2Array(points), fill)

func _line(points: Array[Vector2], width: float = 2.0, tint: Color = TINT) -> void:
	draw_polyline(PackedVector2Array(points), tint, width, true)

func _draw() -> void:
	var scale_factor: float = minf(size.x / 76.0, size.y / 69.0)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * scale_factor)
	match slot:
		"Head":
			_shape([Vector2(-22,20),Vector2(-22,-5),Vector2(-17,-21),Vector2(-6,-28),Vector2(6,-28),Vector2(19,-19),Vector2(22,-5),Vector2(22,20),Vector2(10,14),Vector2(7,-2),Vector2(-7,-2),Vector2(-10,14)])
			_shape([Vector2(-9,-5),Vector2(9,-5),Vector2(0,7)],Color("#171210"))
			draw_line(Vector2(0,4),Vector2(0,23),Color("#171210"),3)
		"Body":
			_shape([Vector2(-17,-27),Vector2(-7,-28),Vector2(-4,-17),Vector2(5,-17),Vector2(8,-28),Vector2(19,-27),Vector2(27,-10),Vector2(17,-4),Vector2(20,26),Vector2(-20,26),Vector2(-17,-4),Vector2(-27,-10)])
			_line([Vector2(-13,-18),Vector2(-9,-6),Vector2(8,-6),Vector2(13,-18)],2,Color("#39291f"))
			_line([Vector2(-13,13),Vector2(13,13)],2,Color("#39291f"))
		"Main Hand":
			_shape([Vector2(-25,18),Vector2(13,-20),Vector2(27,-28),Vector2(21,-11),Vector2(-17,26)])
			_line([Vector2(-31,10),Vector2(-15,27)],6)
			_line([Vector2(-24,24),Vector2(-13,35)],5)
		"Left Ring","Right Ring":
			draw_arc(Vector2(0,4),19,0,TAU,48,TINT,7,true)
			_shape([Vector2(-13,-17),Vector2(-7,-26),Vector2(7,-26),Vector2(13,-17),Vector2(8,-9),Vector2(-8,-9)])
			_line([Vector2(-9,-17),Vector2(0,-22),Vector2(9,-17)],1.4,Color("#51301d"))
		"Waist":
			_shape([Vector2(-29,-10),Vector2(29,-10),Vector2(29,13),Vector2(-29,13)])
			draw_rect(Rect2(-12,-14,24,31),Color("#241b15"))
			draw_rect(Rect2(-8,-10,16,23),TINT,false,3)
			draw_line(Vector2(0,1),Vector2(11,1),TINT,3)
		"Hands":
			_shape([Vector2(-11,25),Vector2(-20,11),Vector2(-17,-9),Vector2(-10,-9),Vector2(-9,-22),Vector2(-1,-24),Vector2(1,-6),Vector2(5,-25),Vector2(12,-25),Vector2(13,-5),Vector2(19,-18),Vector2(25,-16),Vector2(23,5),Vector2(12,25)])
			_line([Vector2(-13,10),Vector2(17,10)],2,Color("#493121"))
		"Eyes":
			draw_arc(Vector2(-19,3),15,0,TAU,40,TINT,5,true)
			draw_arc(Vector2(19,3),15,0,TAU,40,TINT,5,true)
			draw_line(Vector2(-4,0),Vector2(4,0),TINT,4)
			draw_line(Vector2(-34,-1),Vector2(-37,-6),TINT,3)
			draw_line(Vector2(34,-1),Vector2(37,-6),TINT,3)
		"Cloak":
			_shape([Vector2(-12,-28),Vector2(12,-28),Vector2(17,-20),Vector2(21,2),Vector2(27,28),Vector2(-27,28),Vector2(-21,2),Vector2(-17,-20)])
			_line([Vector2(-12,-21),Vector2(12,-21)],2,Color("#4d3022"))
			_line([Vector2(-10,-7),Vector2(-13,24)],2,Color("#4d3022"))
			_line([Vector2(10,-7),Vector2(13,24)],2,Color("#4d3022"))
		"Off Hand":
			_shape([Vector2(-24,-25),Vector2(24,-25),Vector2(22,12),Vector2(0,30),Vector2(-22,12)])
			_line([Vector2(-16,-17),Vector2(16,-17),Vector2(15,9),Vector2(0,22),Vector2(-15,9),Vector2(-16,-17)],2,Color("#413025"))
		"Accessory":
			_shape([Vector2(-16,-14),Vector2(16,-14),Vector2(25,3),Vector2(22,25),Vector2(-22,25),Vector2(-25,3)])
			_shape([Vector2(-12,-23),Vector2(-6,-30),Vector2(6,-30),Vector2(12,-23),Vector2(7,-17),Vector2(-7,-17)])
			_line([Vector2(-13,-10),Vector2(13,-10)],2,Color("#4a342a"))
			_line([Vector2(0,-8),Vector2(0,8)],2,Color("#4a342a"))
		"Feet":
			_shape([Vector2(-26,-24),Vector2(-6,-24),Vector2(-5,12),Vector2(1,18),Vector2(0,27),Vector2(-31,27),Vector2(-33,15),Vector2(-27,11)])
			_shape([Vector2(7,-24),Vector2(27,-24),Vector2(28,10),Vector2(33,14),Vector2(33,27),Vector2(3,27),Vector2(3,18),Vector2(8,12)])
		_:
			draw_circle(Vector2.ZERO,8,TINT)
	draw_set_transform(Vector2.ZERO)
