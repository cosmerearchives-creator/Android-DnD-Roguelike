extends RefCounted
## Distinct, short-lived 3D looks for the Wizard and Forest Gnome spell list.
## Presentation only: every piece is a plain mesh on the cantrip effect node,
## never collides, and finishes inside the effect's lifetime (travel 0.24 s +
## impact 0.5 s). The effect node frees everything when it ends.
## Meshes are low-poly and few per cast so phones stay at frame rate.
const TRAVEL:=0.24
const IMPACT:=0.5
const SPELLS:=["Fire Bolt","Ray of Frost","Acid Splash","Chill Touch","Poison Spray","Shocking Grasp",
	"Witch Bolt","True Strike","Chromatic Orb","Magic Missile","Ray of Sickness",
	"Burning Hands","Thunderwave","Sleep","Fog Cloud","Grease",
	"Blade Ward","Light","Minor Illusion","Mage Armor","Shield","False Life",
	"Protection from Evil and Good","Expeditious Retreat","Longstrider","Jump","Detect Magic"]

static func handles(spell:String)->bool:
	return spell in SPELLS

## Builds the spell's look on fx. Projectiles set fx.impact_delay to TRAVEL.
static func build(fx:Node3D,spell:String,tint:Color)->void:
	match spell:
		"Fire Bolt":_fire_bolt(fx)
		"Ray of Frost":_ray_of_frost(fx)
		"Acid Splash":_acid_splash(fx)
		"Chill Touch":_chill_touch(fx)
		"Poison Spray":_poison_spray(fx)
		"Shocking Grasp":_shocking_grasp(fx)
		"Witch Bolt":_witch_bolt(fx)
		"True Strike":_true_strike(fx)
		"Chromatic Orb":_chromatic_orb(fx,tint)
		"Magic Missile":_magic_missile(fx)
		"Ray of Sickness":_ray_of_sickness(fx)
		"Burning Hands":_burning_hands(fx)
		"Thunderwave":_thunderwave(fx)
		"Sleep":_sleep(fx)
		"Fog Cloud":_fog_cloud(fx)
		"Grease":_grease(fx)
		"Blade Ward":_blade_ward(fx)
		"Light":_light(fx)
		"Minor Illusion":_minor_illusion(fx)
		"Mage Armor":_mage_armor(fx)
		"Shield":_shield(fx)
		"False Life":_false_life(fx)
		"Protection from Evil and Good":_protection(fx)
		"Expeditious Retreat":_expeditious_retreat(fx)
		"Longstrider":_longstrider(fx)
		"Jump":_jump(fx)
		"Detect Magic":_detect_magic(fx)

# ---------------------------------------------------------------- helpers

static func _mat(color:Color,additive:bool=false)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if additive:m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	return m

static func _sphere(r:float,segments:int=10)->SphereMesh:
	var s:=SphereMesh.new()
	s.radius=r
	s.height=r*2.0
	s.radial_segments=segments
	s.rings=maxi(4,segments/2)
	return s

static func _box(size:Vector3)->BoxMesh:
	var b:=BoxMesh.new()
	b.size=size
	return b

static func _cyl(top:float,bottom:float,height:float,sides:int=8)->CylinderMesh:
	var c:=CylinderMesh.new()
	c.top_radius=top
	c.bottom_radius=bottom
	c.height=height
	c.radial_segments=sides
	c.rings=1
	return c

static func _ring(outer:float,inner:float,segments:int=28)->TorusMesh:
	var t:=TorusMesh.new()
	t.outer_radius=outer
	t.inner_radius=inner
	t.rings=segments
	t.ring_segments=6
	return t

static func _add(parent:Node3D,mesh:Mesh,m:Material,at:Vector3)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=m
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position=at
	parent.add_child(n)
	return n

## Points a node's local +Y along a→b (for cylinders and cones).
static func _align_y(n:Node3D,a:Vector3,b:Vector3)->void:
	var dir:=b-a
	if dir.length_squared()<0.000001:return
	dir=dir.normalized()
	var side:=dir.cross(Vector3.UP if absf(dir.y)<0.98 else Vector3.RIGHT).normalized()
	var fwd:=side.cross(dir).normalized()
	n.basis=Basis(side,dir,fwd)

static func _segment(parent:Node3D,a:Vector3,b:Vector3,radius:float,m:Material,taper:float=1.0)->MeshInstance3D:
	var n:=_add(parent,_cyl(radius*taper,radius,maxf(a.distance_to(b),0.01),6),m,(a+b)*0.5)
	_align_y(n,a,b)
	return n

static func _fade(fx:Node3D,m:StandardMaterial3D,duration:float,delay:float=0.0)->void:
	var t:Tween=fx.create_tween()
	if delay>0.0:t.tween_interval(delay)
	t.tween_property(m,"albedo_color:a",0.0,duration)

static func _show_after(fx:Node3D,n:Node3D,delay:float)->void:
	if delay<=0.0:return
	n.visible=false
	var t:Tween=fx.create_tween()
	t.tween_interval(delay)
	t.tween_callback(func():n.visible=true)

static func _flash(fx:Node3D,at:Vector3,color:Color,r0:float,r1:float,duration:float,delay:float=0.0)->void:
	var m:=_mat(color)
	var n:=_add(fx,_sphere(1.0,12),m,at)
	n.scale=Vector3.ONE*r0
	_show_after(fx,n,delay)
	var t:Tween=fx.create_tween()
	if delay>0.0:t.tween_interval(delay)
	t.tween_property(n,"scale",Vector3.ONE*r1,duration).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(m,"albedo_color:a",0.0,duration)

## Small pieces bursting outward from a point; optional gravity drop.
static func _shards(fx:Node3D,at:Vector3,color:Color,count:int,mesh:Mesh,reach:float,duration:float,delay:float=0.0,fall:float=0.0)->void:
	var m:=_mat(color)
	for i in count:
		var angle:float=TAU*float(i)/float(count)+randf_range(-0.3,0.3)
		var out:=Vector3(cos(angle),randf_range(0.1,0.8),sin(angle)).normalized()*reach*randf_range(0.6,1.0)
		var n:=_add(fx,mesh,m,at)
		n.rotation=Vector3(randf()*TAU,randf()*TAU,randf()*TAU)
		_show_after(fx,n,delay)
		var t:Tween=fx.create_tween()
		if delay>0.0:t.tween_interval(delay)
		t.tween_property(n,"position",at+out-Vector3(0,fall,0),duration).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(n,"rotation",n.rotation+Vector3(2,3,1),duration)
	_fade(fx,m,duration,delay)

## Zig-zag bolt from a to b made of thin segments.
static func _bolt(parent:Node3D,a:Vector3,b:Vector3,jitter:float,radius:float,m:Material,steps:int=7)->void:
	var dir:=b-a
	var side:=dir.cross(Vector3.UP)
	if side.length_squared()<0.0001:side=Vector3.RIGHT
	side=side.normalized()
	var up:=side.cross(dir).normalized()
	var prev:=a
	for i in range(1,steps+1):
		var k:=float(i)/float(steps)
		var p:=a.lerp(b,k)
		if i<steps:
			var amount:=jitter*sin(k*PI)
			p+=side*randf_range(-amount,amount)+up*randf_range(-amount,amount)
		_segment(parent,prev,p,radius,m)
		prev=p

static func _feet(fx)->Vector3:
	return fx.start_point-Vector3(0,1.15,0)

static func _target_ground(fx)->Vector3:
	return fx.end_point-Vector3(0,0.9,0)

## Horizontal facing for self spells: away from the active camera.
static func _facing(fx:Node3D)->Vector3:
	var cam:=fx.get_viewport().get_camera_3d() if fx.is_inside_tree() else null
	var f:=Vector3.FORWARD
	if cam:f=-cam.global_basis.z
	f.y=0.0
	return f.normalized() if f.length_squared()>0.001 else Vector3.FORWARD

# --------------------------------------------------------------- cantrips

static func _fire_bolt(fx)->void:
	fx.impact_delay=TRAVEL
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var comet:=Node3D.new()
	fx.add_child(comet)
	comet.position=a
	var flame:=_add(comet,_sphere(0.26,10),_mat(Color(1.0,0.42,0.1,0.85)),Vector3.ZERO)
	flame.scale=Vector3(1.0,1.0,2.6)
	flame.position=Vector3(0,0,0.28)
	_add(comet,_sphere(0.15,8),_mat(Color(1.0,0.93,0.6,1.0)),Vector3.ZERO)
	comet.look_at_from_position(a,b,Vector3.UP if absf((b-a).normalized().y)<0.98 else Vector3.RIGHT)
	var t:Tween=fx.create_tween()
	t.tween_property(comet,"position",b,TRAVEL)
	t.tween_callback(func():comet.visible=false)
	# Ember trail dropped along the path.
	var ember_m:=_mat(Color(1.0,0.55,0.15,0.9))
	for i in 6:
		var k:=float(i+1)/7.0
		var e:=_add(fx,_sphere(0.075,6),ember_m,a.lerp(b,k)+Vector3(randf_range(-0.05,0.05),randf_range(-0.05,0.05),0))
		_show_after(fx,e,TRAVEL*k)
		var et:Tween=fx.create_tween()
		et.tween_interval(TRAVEL*k)
		et.tween_property(e,"position",e.position-Vector3(0,0.25,0),0.35)
		et.parallel().tween_property(e,"scale",Vector3.ONE*0.2,0.35)
	_fade(fx,ember_m,0.3,TRAVEL+0.1)
	_flash(fx,b,Color(1.0,0.55,0.15,0.75),0.3,1.0,0.35,TRAVEL)
	_shards(fx,b,Color(1.0,0.5,0.1,1.0),9,_sphere(0.065,6),0.9,0.45,TRAVEL,0.35)

static func _ray_of_frost(fx)->void:
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var glow_m:=_mat(Color(0.55,0.85,1.0,0.55))
	var core_m:=_mat(Color(0.92,0.98,1.0,1.0))
	var glow:=_segment(fx,a,b,0.15,glow_m)
	var core:=_segment(fx,a,b,0.055,core_m)
	var t:Tween=fx.create_tween()
	t.tween_interval(0.12)
	t.tween_property(glow,"scale",Vector3(0.2,1,0.2),0.3)
	t.parallel().tween_property(core,"scale",Vector3(0.2,1,0.2),0.3)
	_fade(fx,glow_m,0.3,0.12)
	_fade(fx,core_m,0.3,0.15)
	# Ice crystals burst out of the target, frost ring on the ground.
	_shards(fx,b,Color(0.8,0.95,1.0,1.0),7,_cyl(0.0,0.05,0.28,5),0.55,0.45)
	var ring_m:=_mat(Color(0.75,0.92,1.0,0.8))
	var ring:=_add(fx,_ring(0.55,0.42),ring_m,_target_ground(fx)+Vector3(0,0.04,0))
	ring.scale=Vector3.ONE*0.3
	fx.create_tween().tween_property(ring,"scale",Vector3.ONE*1.4,0.45).set_ease(Tween.EASE_OUT)
	_fade(fx,ring_m,0.45,0.05)

static func _acid_splash(fx)->void:
	fx.impact_delay=TRAVEL
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var glob_m:=_mat(Color(0.45,0.9,0.1,0.95))
	var glob:=_add(fx,_sphere(0.22,10),glob_m,a)
	glob.scale=Vector3(1.0,0.8,1.0)
	var t:Tween=fx.create_tween()
	t.tween_method(func(k:float):glob.position=a.lerp(b,k)+Vector3.UP*4.0*k*(1.0-k)*0.9,0.0,1.0,TRAVEL)
	t.tween_callback(func():glob.visible=false)
	# Splash: droplets fall, a puddle spreads under the target.
	_shards(fx,b,Color(0.5,0.95,0.15,1.0),10,_sphere(0.07,6),0.95,0.45,TRAVEL,0.6)
	var pool_m:=_mat(Color(0.55,0.85,0.15,0.6),false)
	var pool:=_add(fx,_cyl(0.6,0.6,0.01,16),pool_m,_target_ground(fx)+Vector3(0,0.03,0))
	pool.scale=Vector3(0.2,1,0.2)
	_show_after(fx,pool,TRAVEL)
	var pt:Tween=fx.create_tween()
	pt.tween_interval(TRAVEL)
	pt.tween_property(pool,"scale",Vector3(1,1,1),0.3).set_ease(Tween.EASE_OUT)
	_fade(fx,pool_m,0.25,TRAVEL+0.22)

static func _chill_touch(fx)->void:
	fx.impact_delay=TRAVEL
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var spirit:=_mat(Color(0.45,0.95,0.82,0.85))
	var hand:=Node3D.new()
	fx.add_child(hand)
	hand.position=a
	_add(hand,_box(Vector3(0.2,0.05,0.2)),spirit,Vector3.ZERO)
	var fingers:Array[Node3D]=[]
	for i in 4:
		var knuckle:=Node3D.new()
		knuckle.position=Vector3(-0.075+0.05*float(i),0,-0.1)
		hand.add_child(knuckle)
		_add(knuckle,_box(Vector3(0.035,0.035,0.16)),spirit,Vector3(0,0,-0.08))
		fingers.append(knuckle)
	var thumb:=Node3D.new()
	thumb.position=Vector3(0.11,0,-0.02)
	thumb.rotation_degrees=Vector3(0,-50,0)
	hand.add_child(thumb)
	_add(thumb,_box(Vector3(0.04,0.04,0.12)),spirit,Vector3(0,0,-0.06))
	fingers.append(thumb)
	hand.scale=Vector3.ONE*2.2
	hand.look_at_from_position(a,b,Vector3.UP if absf((b-a).normalized().y)<0.98 else Vector3.RIGHT)
	var t:Tween=fx.create_tween()
	t.tween_property(hand,"position",b-(b-a).normalized()*0.25,TRAVEL)
	# Clutch at the target.
	for f in fingers:
		t.parallel().tween_property(f,"rotation_degrees:x",-75.0,0.18).set_delay(TRAVEL)
	_fade(fx,spirit,0.3,TRAVEL+0.15)
	# Necrotic wisps trail behind.
	var wisp_m:=_mat(Color(0.65,0.55,0.85,0.7))
	for i in 4:
		var k:=float(i+1)/5.0
		var w:=_add(fx,_sphere(0.09,6),wisp_m,a.lerp(b,k*0.9))
		_show_after(fx,w,TRAVEL*k)
		fx.create_tween().tween_property(w,"position:y",w.position.y+0.35,0.5).set_delay(TRAVEL*k)
	_fade(fx,wisp_m,0.35,TRAVEL)
	_flash(fx,b,Color(0.55,0.95,0.85,0.6),0.15,0.5,0.35,TRAVEL)

static func _poison_spray(fx)->void:
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var m:=_mat(Color(0.5,0.85,0.25,0.55),false)
	for i in 7:
		var k:=float(i+1)/7.0
		var puff:=_add(fx,_sphere(0.18,8),m,a)
		puff.scale=Vector3.ONE*0.3
		var to:=a.lerp(b,k)+Vector3(randf_range(-0.2,0.2),randf_range(-0.1,0.2),randf_range(-0.2,0.2))
		var t:Tween=fx.create_tween()
		t.tween_interval(0.025*float(i))
		t.tween_property(puff,"position",to,0.22).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(puff,"scale",Vector3.ONE*(0.8+k*0.9),0.35)
	_fade(fx,m,0.3,0.18)
	_shards(fx,b,Color(0.6,0.95,0.3,1.0),6,_sphere(0.035,6),0.5,0.4,0.12,0.2)

static func _shocking_grasp(fx)->void:
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var first:=_mat(Color(0.75,0.9,1.0,1.0))
	var second:=_mat(Color(0.75,0.9,1.0,1.0))
	var wave_a:=Node3D.new()
	var wave_b:=Node3D.new()
	fx.add_child(wave_a)
	fx.add_child(wave_b)
	for i in 3:
		_bolt(wave_a,a,b,0.22,0.022,first)
		_bolt(wave_b,a,b,0.22,0.022,second)
	_show_after(fx,wave_b,0.12)
	_fade(fx,first,0.1,0.1)
	_fade(fx,second,0.25,0.22)
	_flash(fx,b,Color(0.7,0.85,1.0,0.8),0.1,0.45,0.25)
	_shards(fx,b,Color(0.85,0.95,1.0,1.0),8,_box(Vector3(0.02,0.02,0.14)),0.55,0.3)

static func _witch_bolt(fx)->void:
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var outer:=_mat(Color(0.55,0.45,1.0,0.8))
	var core:=_mat(Color(0.92,0.9,1.0,1.0))
	var arc:=Node3D.new()
	fx.add_child(arc)
	_bolt(arc,a,b,0.35,0.05,outer,9)
	_bolt(arc,a,b,0.18,0.018,core,9)
	_fade(fx,outer,0.3,0.2)
	_fade(fx,core,0.3,0.2)
	# Crackling coil around the bound target.
	var coil_m:=_mat(Color(0.65,0.55,1.0,0.9))
	for i in 2:
		var coil:=_add(fx,_ring(0.4+0.08*float(i),0.36+0.08*float(i)),coil_m,b-Vector3(0,0.3-0.45*float(i),0))
		fx.create_tween().tween_property(coil,"rotation:y",TAU*(1.0 if i==0 else -1.0),0.5)
	_fade(fx,coil_m,0.3,0.2)

static func _true_strike(fx)->void:
	var b:Vector3=fx.end_point
	var gold:=_mat(Color(1.0,0.85,0.45,0.95))
	var sight:=Node3D.new()
	fx.add_child(sight)
	sight.position=b
	var toward:Vector3=fx.start_point-b
	if toward.length_squared()>0.001:sight.look_at_from_position(b,b-toward,Vector3.UP if absf(toward.normalized().y)<0.98 else Vector3.RIGHT)
	var outer:=_add(sight,_ring(0.5,0.46),gold,Vector3.ZERO)
	outer.rotation_degrees.x=90
	var inner:=_add(sight,_ring(0.27,0.24),gold,Vector3.ZERO)
	inner.rotation_degrees.x=90
	for i in 4:
		var tick:=_add(sight,_box(Vector3(0.04,0.2,0.02)),gold,Vector3.ZERO)
		var ang:=PI*0.5*float(i)
		tick.position=Vector3(cos(ang),sin(ang),0)*0.62
		tick.rotation.z=ang+PI*0.5
	_add(sight,_sphere(0.05,8),_mat(Color(1,1,0.9,1)),Vector3.ZERO)
	sight.scale=Vector3.ONE*1.8
	var t:Tween=fx.create_tween()
	t.tween_property(sight,"scale",Vector3.ONE,0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(sight,"rotation:z",PI*0.5,0.25)
	_fade(fx,gold,0.2,0.3)

static func _chromatic_orb(fx,tint:Color)->void:
	fx.impact_delay=TRAVEL
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var orb:=Node3D.new()
	fx.add_child(orb)
	orb.position=a
	_add(orb,_sphere(0.24,12),_mat(Color(tint.r,tint.g,tint.b,0.95)),Vector3.ZERO)
	_add(orb,_sphere(0.11,8),_mat(Color(1,1,1,1)),Vector3.ZERO)
	var colors:=[Color("#ff7b25"),Color("#8adfff"),Color("#85be38")]
	for i in 3:
		var r:=_add(orb,_ring(0.38,0.35),_mat(colors[i]),Vector3.ZERO)
		r.rotation=Vector3(float(i)*1.05,float(i)*0.6,0)
	var t:Tween=fx.create_tween()
	t.tween_property(orb,"position",b,TRAVEL)
	t.parallel().tween_property(orb,"rotation",Vector3(3,5,2),TRAVEL)
	t.tween_callback(func():orb.visible=false)
	_flash(fx,b,Color(tint.r,tint.g,tint.b,0.85),0.2,0.7,0.35,TRAVEL)
	_shards(fx,b,tint,8,_box(Vector3(0.07,0.07,0.07)),0.7,0.4,TRAVEL,0.25)

static func _magic_missile(fx)->void:
	fx.impact_delay=TRAVEL
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var dir:=(b-a)
	var side:=dir.cross(Vector3.UP)
	side=side.normalized() if side.length_squared()>0.0001 else Vector3.RIGHT
	var dart_m:=_mat(Color(0.6,0.4,1.0,1.0))
	var core_m:=_mat(Color(0.97,0.94,1.0,1.0))
	# Three darts at first level, each on its own curve.
	for i in 3:
		var bend:=side*(float(i)-1.0)*1.1+Vector3.UP*(0.45+0.25*float(i%2))
		var control:=(a+b)*0.5+bend
		var dart:=Node3D.new()
		fx.add_child(dart)
		dart.position=a
		var body:=_add(dart,_cyl(0.0,0.09,0.6,6),dart_m,Vector3.ZERO)
		body.rotation_degrees.x=-90
		var glint:=_add(dart,_sphere(0.07,6),core_m,Vector3(0,0,-0.22))
		glint.scale=Vector3(1,1,1.6)
		var delay:=0.03*float(i)
		var t:Tween=fx.create_tween()
		t.tween_interval(delay)
		t.tween_method(func(k:float):
			var p:=a.lerp(control,k).lerp(control.lerp(b,k),k)
			var ahead:=a.lerp(control,minf(k+0.05,1.0)).lerp(control.lerp(b,minf(k+0.05,1.0)),minf(k+0.05,1.0))
			if (ahead-p).length_squared()>0.00001:dart.look_at_from_position(p,ahead,Vector3.UP if absf((ahead-p).normalized().y)<0.98 else Vector3.RIGHT)
			else:dart.position=p
		,0.0,1.0,TRAVEL-0.06)
		t.tween_callback(func():dart.visible=false)
		_flash(fx,b+side*(float(i)-1.0)*0.12,Color(0.8,0.65,1.0,0.9),0.08,0.35,0.3,TRAVEL-0.06+delay)

static func _ray_of_sickness(fx)->void:
	var a:Vector3=fx.start_point
	var b:Vector3=fx.end_point
	var dir:=b-a
	var side:=dir.cross(Vector3.UP)
	side=side.normalized() if side.length_squared()>0.0001 else Vector3.RIGHT
	var m:=_mat(Color(0.8,0.85,0.25,0.85))
	var prev:=a
	for i in range(1,15):
		var k:=float(i)/14.0
		var p:=a.lerp(b,k)+side*sin(k*TAU*2.5)*0.14*sin(k*PI)+Vector3.UP*cos(k*TAU*2.5)*0.08*sin(k*PI)
		var s:=_segment(fx,prev,p,0.05,m)
		_show_after(fx,s,0.012*float(i))
		prev=p
	_fade(fx,m,0.3,0.2)
	var cloud:=_mat(Color(0.7,0.75,0.2,0.5),false)
	for i in 4:
		var puff:=_add(fx,_sphere(0.2,8),cloud,b+Vector3(randf_range(-0.2,0.2),randf_range(-0.1,0.3),randf_range(-0.2,0.2)))
		puff.scale=Vector3.ONE*0.3
		_show_after(fx,puff,0.17)
		fx.create_tween().tween_property(puff,"scale",Vector3.ONE*1.3,0.4).set_delay(0.17)
	_fade(fx,cloud,0.3,0.2)

# ------------------------------------------------------------ area spells

static func _burning_hands(fx)->void:
	var origin:Vector3=fx.start_point
	var forward:Vector3=(fx.end_point-fx.start_point)*Vector3(1,0,1)
	if forward.length_squared()<0.001:forward=Vector3.FORWARD
	var reach:float=forward.length()
	forward=forward.normalized()
	var colors:=[Color(1.0,0.85,0.35,0.9),Color(1.0,0.55,0.15,0.85),Color(0.95,0.25,0.08,0.8)]
	var mats:Array[StandardMaterial3D]=[]
	for c in colors:mats.append(_mat(c))
	for i in 11:
		var spread:=randf_range(-0.42,0.42) # the 15-ft cone's half angle is ~26.6°
		var dir:=forward.rotated(Vector3.UP,spread)
		var dist:=randf_range(0.25,0.85)*reach
		var base:=origin+Vector3.UP*0.9+dir*dist*0.35
		var tip:=origin+Vector3.UP*randf_range(0.5,1.3)+dir*dist
		var tongue:=_add(fx,_cyl(0.0,0.18+dist*0.06,1.0,6),mats[i%3],(base+tip)*0.5)
		_align_y(tongue,base,tip)
		var length:=base.distance_to(tip)
		tongue.scale=Vector3(0.4,0.1,0.4)
		var t:Tween=fx.create_tween()
		t.tween_interval(0.015*float(i))
		t.tween_property(tongue,"scale",Vector3(1.0,length,1.0),0.18).set_ease(Tween.EASE_OUT)
	for m in mats:_fade(fx,m,0.3,0.2)

static func _thunderwave(fx)->void:
	var c:Vector3=fx.end_point
	var half:float=maxf(fx.area_radius,0.5)
	var shell_m:=_mat(Color(0.7,0.85,1.0,0.16))
	var shell:=_add(fx,_box(Vector3(2.0*half,1.0*half,2.0*half)),shell_m,c+Vector3(0,0.5*half,0))
	shell.scale=Vector3.ONE*0.15
	var t:Tween=fx.create_tween()
	t.tween_property(shell,"scale",Vector3.ONE,0.2).set_ease(Tween.EASE_OUT)
	_fade(fx,shell_m,0.3,0.15)
	var ring_m:=_mat(Color(0.6,0.8,1.0,0.9))
	for i in 2:
		var ring:=_add(fx,_ring(1.0,0.965,40),ring_m,c+Vector3(0,0.08+0.5*float(i),0))
		ring.scale=Vector3.ONE*0.2
		fx.create_tween().tween_property(ring,"scale",Vector3.ONE*half*1.35,0.35).set_delay(0.06*float(i)).set_ease(Tween.EASE_OUT)
	_fade(fx,ring_m,0.3,0.15)

static func _sleep(fx)->void:
	var c:Vector3=fx.end_point
	var r:float=maxf(fx.area_radius,1.0)
	var mote_m:=_mat(Color(0.82,0.72,1.0,0.95))
	for i in 16:
		var ang:=randf()*TAU
		var d:=sqrt(randf())*r*0.85
		var at:=c+Vector3(cos(ang)*d,randf_range(1.6,2.8),sin(ang)*d)
		var mote:=_add(fx,_sphere(0.06,6),mote_m,at)
		var t:Tween=fx.create_tween()
		t.tween_property(mote,"position",at+Vector3(randf_range(-0.3,0.3),-1.3,randf_range(-0.3,0.3)),0.5).set_ease(Tween.EASE_IN_OUT)
	_fade(fx,mote_m,0.25,0.25)
	var veil_m:=_mat(Color(0.55,0.45,0.85,0.22),false)
	var veil:=_add(fx,_cyl(r,r,0.01,32),veil_m,c+Vector3(0,0.05,0))
	veil.scale=Vector3(0.3,1,0.3)
	fx.create_tween().tween_property(veil,"scale",Vector3.ONE,0.3).set_ease(Tween.EASE_OUT)
	_fade(fx,veil_m,0.25,0.25)

static func _fog_cloud(fx)->void:
	var c:Vector3=fx.end_point
	var r:float=maxf(fx.area_radius,1.0)
	var m:=_mat(Color(0.72,0.8,0.88,0.4),false)
	for i in 10:
		var ang:=TAU*float(i)/10.0+randf_range(-0.2,0.2)
		var d:=randf_range(0.2,0.7)*r
		var puff:=_add(fx,_sphere(1.0,10),m,c+Vector3(cos(ang)*d,randf_range(0.4,1.4),sin(ang)*d))
		puff.scale=Vector3.ONE*0.2
		fx.create_tween().tween_property(puff,"scale",Vector3.ONE*randf_range(0.9,1.6),0.4).set_delay(0.02*float(i)).set_ease(Tween.EASE_OUT)
	_fade(fx,m,0.2,0.3)

static func _grease(fx)->void:
	var c:Vector3=fx.end_point
	var half:float=maxf(fx.area_radius,0.5)
	var slick:=StandardMaterial3D.new()
	slick.albedo_color=Color(0.22,0.16,0.05,0.85)
	slick.roughness=0.05
	slick.metallic=0.3
	slick.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var sheet:=_add(fx,_box(Vector3(2.0*half,0.02,2.0*half)),slick,c+Vector3(0,0.03,0))
	sheet.scale=Vector3(0.2,1,0.2)
	fx.create_tween().tween_property(sheet,"scale",Vector3.ONE,0.25).set_ease(Tween.EASE_OUT)
	_fade(fx,slick,0.2,0.3)
	var drop_m:=_mat(Color(0.75,0.55,0.15,0.9))
	for i in 8:
		var at:=c+Vector3(randf_range(-half,half)*0.8,1.4,randf_range(-half,half)*0.8)
		var drop:=_add(fx,_sphere(0.05,6),drop_m,at)
		drop.scale=Vector3(1,1.6,1)
		fx.create_tween().tween_property(drop,"position:y",c.y+0.05,0.3).set_delay(0.02*float(i)).set_ease(Tween.EASE_IN)
	_fade(fx,drop_m,0.15,0.32)

# --------------------------------------------------------- self and buffs

static func _blade_ward(fx)->void:
	var spin:=Node3D.new()
	fx.add_child(spin)
	spin.position=fx.start_point-Vector3(0,0.2,0)
	var m:=_mat(Color(0.92,0.88,0.7,0.95))
	for i in 6:
		var ang:=TAU*float(i)/6.0
		var blade:=_add(spin,_cyl(0.0,0.035,0.42,4),m,Vector3(cos(ang),0,sin(ang))*0.72)
		blade.rotation=Vector3(PI*0.5,-ang,0)
	var t:Tween=fx.create_tween()
	t.tween_property(spin,"rotation:y",TAU*1.3,0.5)
	t.parallel().tween_property(spin,"scale",Vector3(0.75,1,0.75),0.5)
	_fade(fx,m,0.2,0.3)

static func _light(fx)->void:
	var at:Vector3=fx.start_point+_facing(fx)*0.35
	var core_m:=_mat(Color(1.0,0.97,0.82,1.0))
	var halo_m:=_mat(Color(1.0,0.9,0.6,0.35))
	var core:=_add(fx,_sphere(0.1,10),core_m,at)
	var halo:=_add(fx,_sphere(0.3,10),halo_m,at)
	var t:Tween=fx.create_tween()
	t.tween_property(core,"position",at+Vector3(0,0.75,0),0.4).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(halo,"position",at+Vector3(0,0.75,0),0.4).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(halo,"scale",Vector3.ONE*1.8,0.4)
	_fade(fx,halo_m,0.2,0.3)
	_fade(fx,core_m,0.15,0.35)

static func _minor_illusion(fx)->void:
	var at:Vector3=_feet(fx)+_facing(fx)*1.6+Vector3(0,0.4,0)
	var image_m:=_mat(Color(0.8,0.7,1.0,0.35),false)
	var frame_m:=_mat(Color(0.85,0.75,1.0,0.9))
	var image:=_add(fx,_box(Vector3(0.7,0.7,0.7)),image_m,at)
	var frames:=Node3D.new()
	frames.position=at
	fx.add_child(frames)
	for i in 2:
		var f:=_add(frames,_ring(0.62,0.58,24),frame_m,Vector3.ZERO)
		f.rotation=Vector3(PI*0.5*float(i),0,PI*0.25)
	image.scale=Vector3(1,0.05,1)
	var t:Tween=fx.create_tween()
	t.tween_property(image,"scale",Vector3.ONE,0.2).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(frames,"rotation:y",TAU,0.5)
	_fade(fx,image_m,0.2,0.3)
	_fade(fx,frame_m,0.2,0.3)

static func _mage_armor(fx)->void:
	var shell:=Node3D.new()
	fx.add_child(shell)
	shell.position=fx.start_point-Vector3(0,0.25,0)
	var m:=_mat(Color(0.62,0.78,1.0,0.75))
	var plate:=_cyl(0.13,0.13,0.015,6)
	# Hex plates spread over an upright ellipsoid around the body.
	var count:=14
	for i in count:
		var y:=1.0-2.0*(float(i)+0.5)/float(count)
		var rr:=sqrt(1.0-y*y)
		var ang:=float(i)*2.39996
		var dir:=Vector3(cos(ang)*rr,y,sin(ang)*rr)
		var p:=_add(shell,plate,m,Vector3(dir.x*0.6,dir.y*0.95,dir.z*0.6))
		_align_y(p,Vector3.ZERO,dir)
	shell.scale=Vector3.ONE*1.5
	var t:Tween=fx.create_tween()
	t.tween_property(shell,"scale",Vector3.ONE*0.9,0.3).set_ease(Tween.EASE_OUT)
	_fade(fx,m,0.2,0.3)

static func _shield(fx)->void:
	var at:Vector3=fx.start_point
	var bubble_m:=_mat(Color(0.55,0.7,1.0,0.3))
	var rim_m:=_mat(Color(0.75,0.85,1.0,0.95))
	var bubble:=_add(fx,_sphere(1.0,16),bubble_m,at-Vector3(0,0.2,0))
	bubble.scale=Vector3(0.5,0.6,0.5)
	var rim:=_add(fx,_ring(0.95,0.88,32),rim_m,at+_facing(fx)*0.5)
	rim.look_at_from_position(rim.position,rim.position+_facing(fx),Vector3.UP)
	rim.rotate_object_local(Vector3.RIGHT,PI*0.5)
	rim.scale=Vector3.ONE*0.4
	var t:Tween=fx.create_tween()
	t.tween_property(bubble,"scale",Vector3(0.9,1.15,0.9),0.15).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rim,"scale",Vector3.ONE,0.15).set_ease(Tween.EASE_OUT)
	_fade(fx,bubble_m,0.3,0.2)
	_fade(fx,rim_m,0.3,0.2)

static func _false_life(fx)->void:
	var center:Vector3=fx.start_point-Vector3(0,0.2,0)
	var wisp_m:=_mat(Color(0.5,0.8,0.55,0.9))
	for i in 7:
		var ang:=TAU*float(i)/7.0
		var w:=_add(fx,_sphere(0.06,6),wisp_m,center+Vector3(cos(ang)*0.95,-0.7+0.12*float(i),sin(ang)*0.95))
		fx.create_tween().tween_method(func(k:float):
			var a2:=ang+k*PI*1.5
			var rad:=0.95*(1.0-k)
			w.position=center+Vector3(cos(a2)*rad,lerpf(-0.7+0.12*float(i),0.1,k),sin(a2)*rad)
		,0.0,1.0,0.35)
	_fade(fx,wisp_m,0.15,0.3)
	_flash(fx,center+Vector3(0,0.1,0),Color(0.45,0.75,0.5,0.55),0.15,0.6,0.3,0.3)

static func _protection(fx)->void:
	var feet:=_feet(fx)
	var gold:=_mat(Color(1.0,0.9,0.6,0.95))
	var ring:=_add(fx,_ring(1.0,0.93,32),gold,feet+Vector3(0,0.05,0))
	var runes:=Node3D.new()
	runes.position=feet+Vector3(0,0.06,0)
	fx.add_child(runes)
	for i in 8:
		var ang:=TAU*float(i)/8.0
		var mark:=_add(runes,_box(Vector3(0.05,0.02,0.18)),gold,Vector3(cos(ang),0,sin(ang))*0.8)
		mark.rotation.y=-ang
	var ward_m:=_mat(Color(1.0,0.92,0.7,0.18))
	var ward:=_add(fx,_cyl(0.98,0.98,2.0,24),ward_m,feet+Vector3(0,1.0,0))
	ward.scale=Vector3(1,0.05,1)
	var t:Tween=fx.create_tween()
	t.tween_property(ward,"scale",Vector3.ONE,0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(runes,"rotation:y",PI*0.5,0.5)
	ring.scale=Vector3.ONE*0.6
	t.parallel().tween_property(ring,"scale",Vector3.ONE,0.2)
	_fade(fx,gold,0.2,0.3)
	_fade(fx,ward_m,0.2,0.3)

static func _expeditious_retreat(fx)->void:
	var feet:=_feet(fx)
	var f:=_facing(fx)
	var side:=f.cross(Vector3.UP).normalized()
	var m:=_mat(Color(0.85,0.97,1.0,0.8))
	for i in 9:
		var at:=feet+side*randf_range(-0.45,0.45)+Vector3.UP*randf_range(0.1,1.0)+f*0.5
		var streak:=_add(fx,_box(Vector3(0.025,0.025,0.65)),m,at)
		streak.look_at_from_position(at,at+f,Vector3.UP)
		var t:Tween=fx.create_tween()
		t.tween_interval(0.03*float(i))
		t.tween_property(streak,"position",at-f*1.3,0.25).set_ease(Tween.EASE_IN)
	_fade(fx,m,0.2,0.28)

static func _longstrider(fx)->void:
	var feet:=_feet(fx)+Vector3(0,0.03,0)
	var f:=_facing(fx)
	var side:=f.cross(Vector3.UP).normalized()
	var m:=_mat(Color(0.8,0.92,0.45,0.95))
	for i in 5:
		var at:=feet+f*(0.3+0.5*float(i))+side*(0.13 if i%2==0 else -0.13)
		var step:=_add(fx,_cyl(0.11,0.11,0.01,10),m,at)
		step.scale=Vector3(1,1,1.9)
		step.look_at_from_position(at,at+f,Vector3.UP)
		_show_after(fx,step,0.06*float(i))
	_fade(fx,m,0.2,0.3)

static func _jump(fx)->void:
	var feet:=_feet(fx)
	var m:=_mat(Color(0.7,0.95,0.85,0.9))
	for i in 3:
		var ring:=_add(fx,_ring(0.45,0.4,24),m,feet+Vector3(0,0.05,0))
		var t:Tween=fx.create_tween()
		t.tween_interval(0.07*float(i))
		t.tween_property(ring,"position",feet+Vector3(0,0.6+0.6*float(i),0),0.3).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(ring,"scale",Vector3.ONE*(1.2+0.3*float(i)),0.3)
	for k in 2:
		var chevron:=Node3D.new()
		chevron.position=fx.start_point+Vector3(0,0.9+0.3*float(k),0)
		fx.add_child(chevron)
		for s in [-1.0,1.0]:
			var arm:=_add(chevron,_box(Vector3(0.3,0.05,0.05)),m,Vector3(s*0.11,0,0))
			arm.rotation.z=-s*0.7
		fx.create_tween().tween_property(chevron,"position:y",chevron.position.y+0.6,0.4).set_delay(0.05*float(k))
	_fade(fx,m,0.2,0.3)

static func _detect_magic(fx)->void:
	var feet:=_feet(fx)
	var m:=_mat(Color(0.78,0.6,1.0,0.9))
	for i in 2:
		var ring:=_add(fx,_ring(1.0,0.975,48),m,feet+Vector3(0,0.05,0))
		ring.scale=Vector3.ONE*0.3
		fx.create_tween().tween_property(ring,"scale",Vector3.ONE*3.5,0.45).set_delay(0.12*float(i)).set_ease(Tween.EASE_OUT)
	var eye:=Node3D.new()
	eye.position=fx.start_point+Vector3(0,0.85,0)
	fx.add_child(eye)
	var lid:=_add(eye,_ring(0.2,0.17,24),m,Vector3.ZERO)
	lid.scale=Vector3(1.4,1,0.7)
	lid.rotation.x=PI*0.5
	_add(eye,_sphere(0.07,8),_mat(Color(0.95,0.9,1.0,1.0)),Vector3.ZERO)
	eye.look_at_from_position(eye.position,eye.position+_facing(fx),Vector3.UP)
	_fade(fx,m,0.2,0.3)
