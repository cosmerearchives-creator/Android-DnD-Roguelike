extends Control
## Bevel-cut metallic-gold pause menu frame, drawn procedurally.
## No raster assets or imported textures are used.
var fill:Color=Color("#050403")
var edge:Color=Color("#edcf92")
var cut:float=15.0
var line_width:float=2.0
var active:bool=false

func _draw()->void:
	if size.x<2.0 or size.y<2.0:return
	var w:float=size.x
	var h:float=size.y
	var c:float=minf(cut,minf(w,h)*0.18)
	var shape:=PackedVector2Array([
		Vector2(c,0.0),Vector2(w-c,0.0),
		Vector2(w,c),Vector2(w,h-c),
		Vector2(w-c,h),Vector2(c,h),
		Vector2(0.0,h-c),Vector2(0.0,c)])
	draw_colored_polygon(shape,Color("#785330") if active else fill)
	if active:
		# A brushed-gold vertical reflection on the reference's active
		# controls. Only procedural 2D strokes; no texture is resampled.
		var bands:Array[Color]=[
			Color("#e9c88e"),Color("#9d7243"),
			Color("#765536"),Color("#88603b"),Color("#d4a665")]
		for y in range(2,int(h-2)):
			var t:float=float(y)/h
			var scaled:float=t*4.0
			var section:int=clampi(int(floor(scaled)),0,3)
			var shade:Color=bands[section].lerp(bands[section+1],scaled-float(section))
			var inset:float=0.0
			if float(y)<c:inset=c-float(y)
			elif float(y)>h-c:inset=c-(h-float(y))
			draw_line(Vector2(inset+1.0,float(y)),Vector2(w-inset-1.0,float(y)),shade,1.0)
		draw_line(Vector2(c+2.0,3.0),Vector2(w-c-2.0,3.0),Color("#ffebaf",0.72),1.3)
	shape.append(shape[0])
	draw_polyline(shape,edge,line_width,true)
