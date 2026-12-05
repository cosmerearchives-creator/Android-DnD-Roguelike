extends Control
## Simple bevel-cut lines matching the user supplied minimal inventory reference.
var fill: Color = Color("#050403")
var edge: Color = Color("#bb9979")
var cut: float = 12.0
var line_width: float = 2.0
var active: bool = false

func _draw() -> void:
	var c: float = minf(cut,minf(size.x,size.y)*0.18)
	var pts:=PackedVector2Array([
		Vector2(c,0),Vector2(size.x-c,0),Vector2(size.x,c),
		Vector2(size.x,size.y-c),Vector2(size.x-c,size.y),
		Vector2(c,size.y),Vector2(0,size.y-c),Vector2(0,c)])
	draw_colored_polygon(pts,Color("#7d5837") if active else fill)
	pts.append(pts[0])
	draw_polyline(pts,edge,line_width,true)
