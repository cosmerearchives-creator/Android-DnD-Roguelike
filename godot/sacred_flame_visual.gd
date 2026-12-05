extends Node3D
## Procedural 2014 Sacred Flame visuals: descending radiance, tongues of
## divine fire, ground impact, floating damage/save feedback and a chime.
## All geometry is unrigged, generated at runtime from standard Godot primitives.
## Gameplay never depends on the effect's lifetime or rendering.
const GOLD:=Color(1.0,0.71,0.16,0.60)
const AMBER:=Color(1.0,0.42,0.07,0.72)
const CORE:=Color(1.0,0.94,0.53,0.82)
const SAVE_COLOR:=Color(0.67,0.80,1.0,0.60)
const DURATION:=0.90
var _age:float=0.0
var _saved:bool=false
var _damage:int=0
var _target:Node3D
var _point:Vector3=Vector3.ZERO
var _rays:Array[MeshInstance3D]=[]
var _tongues:Array[MeshInstance3D]=[]
var _sparks:Array[MeshInstance3D]=[]
var _halo:MeshInstance3D
var _flame:MeshInstance3D
var _light:OmniLight3D
var _floating:Label3D
var _audio:AudioStreamPlayer
static var _chime:AudioStreamWAV

func configure(target:Node3D,saved:bool=false,damage:int=0)->void:
	_target=target
	_saved=saved
	_damage=maxi(0,damage)
	_point=target.global_position if is_instance_valid(target) else global_position
	if is_inside_tree():_update_target()

static func _emissive(color:Color)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=color
	mat.emission_enabled=true
	mat.emission=color
	mat.emission_energy_multiplier=1.15
	return mat

static func _sound()->AudioStreamWAV:
	if _chime!=null:return _chime
	# Original synthetic audio generated once. No new packaged asset.
	var hz:int=22050
	var length:int=roundi(0.40*float(hz))
	var samples:=PackedByteArray()
	samples.resize(length*2)
	for i in length:
		var t:float=float(i)/float(hz)
		var envelope:float=minf(1.0,t/0.018)*pow(maxf(0.0,1.0-t/0.40),2.1)
		var frequency:float=630.0+340.0*minf(t/0.28,1.0)
		var value:float=(sin(TAU*frequency*t)+0.29*sin(TAU*frequency*1.5*t)+0.13*sin(TAU*frequency*2.03*t))*envelope
		var pcm:int=roundi(clampf(value*0.23,-1.0,1.0)*32767.0)
		samples[i*2]=pcm&255
		samples[i*2+1]=(pcm>>8)&255
	_chime=AudioStreamWAV.new()
	_chime.format=AudioStreamWAV.FORMAT_16_BITS
	_chime.mix_rate=hz
	_chime.stereo=false
	_chime.data=samples
	return _chime

func _ready()->void:
	var shaft:=CylinderMesh.new()
	shaft.top_radius=0.09
	shaft.bottom_radius=0.16
	shaft.height=2.35
	shaft.radial_segments=8
	var beam_mat:=_emissive(SAVE_COLOR if _saved else GOLD)
	for index in 3:
		var ray:=MeshInstance3D.new()
		ray.name="DivineRay%d"%index
		ray.mesh=shaft
		ray.material_override=beam_mat
		ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ray)
		_rays.append(ray)
	var fire_mesh:=CylinderMesh.new()
	fire_mesh.top_radius=0.0
	fire_mesh.bottom_radius=0.20
	fire_mesh.height=1.22
	fire_mesh.radial_segments=7
	for index in 6:
		var tongue:=MeshInstance3D.new()
		tongue.name="DivineFlameTongue%d"%index
		tongue.mesh=fire_mesh
		tongue.material_override=_emissive(SAVE_COLOR if _saved else AMBER if index%2==0 else GOLD)
		tongue.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tongue)
		_tongues.append(tongue)
	var core_mesh:=SphereMesh.new()
	core_mesh.radius=0.33
	core_mesh.height=0.66
	core_mesh.radial_segments=12
	core_mesh.rings=6
	_flame=MeshInstance3D.new()
	_flame.name="SacredFlameCore"
	_flame.mesh=core_mesh
	_flame.material_override=_emissive(SAVE_COLOR if _saved else CORE)
	_flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	var ring:=TorusMesh.new()
	ring.inner_radius=0.47
	ring.outer_radius=0.54
	ring.rings=20
	ring.ring_segments=8
	_halo=MeshInstance3D.new()
	_halo.name="SacredFlameImpactRing"
	_halo.mesh=ring
	_halo.material_override=_emissive(SAVE_COLOR if _saved else GOLD)
	_halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	var spark_mesh:=SphereMesh.new()
	spark_mesh.radius=0.045
	spark_mesh.height=0.09
	spark_mesh.radial_segments=6
	spark_mesh.rings=4
	for index in 7:
		var spark:=MeshInstance3D.new()
		spark.name="SacredSpark%d"%index
		spark.mesh=spark_mesh
		spark.material_override=_emissive(SAVE_COLOR if _saved else CORE)
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spark)
		_sparks.append(spark)
	_light=OmniLight3D.new()
	_light.name="SacredFlameLight"
	_light.light_color=SAVE_COLOR if _saved else GOLD
	_light.light_energy=1.2
	_light.omni_range=5.0
	_light.shadow_enabled=false
	add_child(_light)
	_floating=Label3D.new()
	_floating.name="CombatDamageLabel"
	_floating.text="SAVED" if _saved else "-%d RADIANT" % _damage
	_floating.font_size=64
	_floating.pixel_size=0.003
	_floating.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_floating.no_depth_test=true
	_floating.modulate=Color(0.76,0.88,1.0) if _saved else Color(1.0,0.83,0.28)
	_floating.outline_size=7
	add_child(_floating)
	_audio=AudioStreamPlayer.new()
	_audio.name="SacredFlameChime"
	_audio.stream=_sound()
	_audio.volume_db=-14.0
	add_child(_audio)
	_audio.play()
	_update_target()
	_update_visual(0.0)

func _update_target()->void:
	if is_instance_valid(_target):_point=_target.global_position
	global_position=_point

func _process(delta:float)->void:
	_age+=maxf(0.0,delta)
	_update_target()
	_update_visual(_age/DURATION)
	if _age>=DURATION:queue_free()

func _update_visual(progress:float)->void:
	var t:float=clampf(progress,0.0,1.0)
	var descent:float=smoothstep(0.0,0.27,t)
	var impact:float=smoothstep(0.22,0.45,t)
	var fade:float=1.0-smoothstep(0.58,1.0,t)
	for index in _rays.size():
		var ray:=_rays[index]
		var a:float=float(index)*TAU/3.0
		ray.position=Vector3(cos(a)*0.23,4.2-2.1*descent,sin(a)*0.23)
		ray.scale=Vector3(0.43 if index==0 else 0.17,maxf(0.02,1.0-0.68*descent),0.43 if index==0 else 0.17)*maxf(0.01,1.0-smoothstep(0.18,0.55,t))
	for index in _tongues.size():
		var tongue:=_tongues[index]
		var angle:float=TAU*float(index)/float(_tongues.size())+t*0.65
		var radius:float=0.35+0.12*sin(t*TAU*2.0+index)
		tongue.position=Vector3(cos(angle)*radius,0.65+0.17*sin(t*TAU*2.2+index*1.7),sin(angle)*radius)
		tongue.rotation=Vector3(0.15*cos(angle),0,0.15*sin(angle))
		var width:float=(0.66+0.16*sin(t*TAU*3.0+index))*impact*fade
		tongue.scale=Vector3(maxf(0.01,width),maxf(0.01,0.6+0.55*impact),maxf(0.01,width))
	if is_instance_valid(_flame):
		_flame.position=Vector3(0,0.86+0.18*sin(t*TAU*1.6),0)
		_flame.scale=Vector3.ONE*maxf(0.01,impact*fade*0.76)
	if is_instance_valid(_halo):
		_halo.position=Vector3(0,0.09,0)
		_halo.scale=Vector3.ONE*maxf(0.01,(0.5+impact*1.55)*fade)
	for index in _sparks.size():
		var spark:=_sparks[index]
		var phase:float=fposmod(t*1.1+float(index)/7.0,1.0)
		var a:float=float(index)*TAU/7.0+t*1.5
		spark.position=Vector3(cos(a)*(0.15+0.35*phase),0.6+1.8*phase,sin(a)*(0.15+0.35*phase))
		spark.scale=Vector3.ONE*maxf(0.01,impact*fade*(1.0-phase)*1.5)
	if is_instance_valid(_floating):
		_floating.position=Vector3(0,2.25+0.48*t,0)
		var tint:Color=_floating.modulate
		tint.a=fade
		_floating.modulate=tint
	if is_instance_valid(_light):
		_light.position=Vector3(0,1.0,0)
		_light.light_energy=1.8*impact*fade
