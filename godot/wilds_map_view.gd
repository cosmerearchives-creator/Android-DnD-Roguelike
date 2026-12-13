extends Control
## One drawing of the Wilds map: the small one that follows the player, or the whole world.
const DATA:=preload("res://procedural_expedition_data.gd")
const GOLD:=Color("#cba266")
const RUNE:=Color(0.45,0.82,1.0)
const DARK:=Color(0.03,0.04,0.05,0.92)
var map:CanvasLayer
var radius_m:=130.0
var whole:=false

func _ready()->void:
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func to_map(at:Vector2)->Vector2:
	var centre:Vector2=Vector2.ZERO if whole else map.player_at()
	return size/2.0+(at-centre)*(size.x/(radius_m*2.0))

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	var centre:Vector2=Vector2.ZERO if whole else map.player_at()
	var per_metre:float=map.IMAGE_PX/(DATA.HALF*2.0)
	var source:=Rect2((centre-Vector2.ONE*radius_m+Vector2.ONE*DATA.HALF)*per_metre,Vector2.ONE*radius_m*2.0*per_metre)
	draw_texture_rect_region(map.terrain,Rect2(Vector2.ZERO,size),source)
	# The way home.
	var portal:=to_map(Vector2.ZERO).clamp(Vector2.ONE*9.0,size-Vector2.ONE*9.0)
	draw_circle(portal,6.0,DARK)
	draw_arc(portal,6.0,0.0,TAU,20,GOLD,2.5,true)
	for marker in map.markers:
		if not marker.found:continue
		# Anything off the edge of the small map sits on its rim, to show the way.
		var at:=to_map(marker.at).clamp(Vector2.ONE*12.0,size-Vector2.ONE*12.0)
		_symbol(at,map.symbol(marker))
		var needs:String=map.hint_for(marker) if marker.kind=="event" else ""
		if needs!="":draw_string(get_theme_default_font(),at+Vector2(-40,23),needs,HORIZONTAL_ALIGNMENT_CENTER,80,13,Color.WHITE)
	var me:=to_map(map.player_at())
	var ahead:Vector2=map.heading()
	var side:=ahead.orthogonal()
	var arrow:=PackedVector2Array([me+ahead*10.0,me-ahead*7.0+side*6.0,me-ahead*3.0,me-ahead*7.0-side*6.0])
	draw_colored_polygon(arrow,Color.WHITE)
	draw_polyline(arrow+PackedVector2Array([arrow[0]]),DARK,1.5,true)
	draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2.0),GOLD,false,2.0)
	if whole:
		var font:=get_theme_default_font()
		draw_string(font,Vector2(14,26),"ECLIPSED WILDS",HORIZONTAL_ALIGNMENT_LEFT,-1,20,GOLD)
		draw_string(font,Vector2(14,size.y-14),"Ring: portal    ?: unsolved event    Red: large creature    Tap or press M to close",
			HORIZONTAL_ALIGNMENT_LEFT,size.x-28,15,Color.WHITE)

func _symbol(at:Vector2,kind:String)->void:
	if kind=="creature":
		var diamond:=PackedVector2Array([at+Vector2(0,-10),at+Vector2(9,0),at+Vector2(0,10),at+Vector2(-9,0)])
		draw_colored_polygon(diamond,Color(0.86,0.2,0.16))
		draw_polyline(diamond+PackedVector2Array([diamond[0]]),DARK,2.0,true)
		return
	draw_circle(at,11.0,DARK)
	draw_arc(at,11.0,0.0,TAU,24,RUNE if kind=="rune" else GOLD,2.0,true)
	if kind=="shrine":
		var star:=PackedVector2Array()
		for i in 8:star.append(at+Vector2.from_angle(TAU*i/8.0-PI/2.0)*(8.0 if i%2==0 else 2.5))
		draw_colored_polygon(star,Color(1.0,0.88,0.5))
		return
	if kind=="trap":
		# Two toothed jaws.
		var iron:=Color(0.95,0.62,0.35)
		for flip in [-1.0,1.0]:
			var teeth:=PackedVector2Array()
			for i in 5:teeth.append(at+Vector2(-7.0+3.5*i,flip*(1.5 if i%2==1 else 5.5)))
			draw_polyline(teeth,iron,2.0,true)
		return
	if kind=="talk":
		# A speech bubble.
		var ink:=Color(0.7,0.95,0.6)
		draw_polyline(PackedVector2Array([at+Vector2(-6,-5),at+Vector2(6,-5),at+Vector2(6,3),at+Vector2(0,3),at+Vector2(-4,7),at+Vector2(-3,3),at+Vector2(-6,3),at+Vector2(-6,-5)]),ink,2.0,true)
		return
	if kind=="purse":
		# A tied coin purse.
		var leather:=Color(0.9,0.78,0.45)
		draw_circle(at+Vector2(0,2),5.5,leather)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-7),at+Vector2(4,-7),at+Vector2(1.5,-2),at+Vector2(-1.5,-2)]),leather)
		return
	if kind=="paw":
		var fur:=Color(0.88,0.88,0.92)
		draw_circle(at+Vector2(0,3),3.8,fur)
		for toe in [Vector2(-5,-1),Vector2(-2,-5),Vector2(2,-5),Vector2(5,-1)]:draw_circle(at+toe,1.9,fur)
		return
	if kind=="goblin":
		var skin:=Color(0.5,0.85,0.35)
		for side in [-1.0,1.0]:
			draw_colored_polygon(PackedVector2Array([at+Vector2(side*4,-2),at+Vector2(side*10,-6),at+Vector2(side*5,2)]),skin)
		draw_circle(at,5.0,skin)
		for side in [-1.0,1.0]:draw_circle(at+Vector2(side*2,-1),1.2,DARK)
		return
	if kind=="book":
		var page:=Color(0.95,0.88,0.66)
		draw_rect(Rect2(at+Vector2(-7,-5),Vector2(14,10)),page)
		draw_line(at+Vector2(0,-5),at+Vector2(0,5),DARK,1.5)
		for y in [-2.0,1.0]:
			draw_line(at+Vector2(-5,y),at+Vector2(-2,y),DARK,1.0)
			draw_line(at+Vector2(2,y),at+Vector2(5,y),DARK,1.0)
		return
	if kind=="leaf":
		var green:=Color(0.45,0.9,0.4)
		draw_colored_polygon(PackedVector2Array([at+Vector2(0,-8),at+Vector2(5,-2),at+Vector2(3,4),at+Vector2(0,6),at+Vector2(-3,4),at+Vector2(-5,-2)]),green)
		draw_line(at+Vector2(0,8),at+Vector2(0,-4),DARK,1.5,true)
		return
	if kind=="rune":
		draw_line(at+Vector2(0,-7),at+Vector2(0,7),RUNE,2.0,true)
		draw_line(at+Vector2(0,-6),at+Vector2(5,-2),RUNE,2.0,true)
		draw_line(at+Vector2(0,-1),at+Vector2(5,3),RUNE,2.0,true)
		draw_line(at+Vector2(0,3),at+Vector2(-5,7),RUNE,2.0,true)
	else:
		draw_string(get_theme_default_font(),at+Vector2(-9,6),kind,HORIZONTAL_ALIGNMENT_CENTER,18,17,Color.WHITE)
