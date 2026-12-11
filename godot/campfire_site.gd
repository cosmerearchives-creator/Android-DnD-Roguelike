@tool
extends StaticBody3D
## The supplied Blender/FBX animated campfire: 29 independent flame cards,
## original 120-frame transforms, original HD color/normal/roughness maps.
# Full-quality 29-card animated fire is heavy on mobile. Do not preload the
# source while parsing world.gd; load only when the player approaches.
const SCENE_PATH := "res://assets/campfire/campfire_animated.glb"
const SCALE_FACTOR:=1.4
# The original FBX has three flame cards whose transforms omitted their
# 0.01 static scale on export. Their position/rotation animation tracks are
# intact; apply missing scale only to these 3 nodes. Never shrink the logs.
const UNSCALED_FLAME_CARDS:=["fire_part_05","fire_part_011","fire_part_013"]
var visual:Node3D
var animator:AnimationPlayer
var light:OmniLight3D
var flicker_time:=0.0
var extinguished:=false
var thaumaturgy_left:=0.0

func _ready() -> void:
    name="TavernCampfire"
    collision_layer=1
    collision_mask=1
    visual=(load(SCENE_PATH) as PackedScene).instantiate()
    visual.name="OriginalAnimatedCampfire"
    add_child(visual)
    visual.scale=Vector3.ONE*SCALE_FACTOR
    # The imported authored fire is ~1 meter across. It remains at source
    # scale except the single uniform game-prop scale shown above.
    var minimum:=_bottom(visual,Transform3D.IDENTITY)
    if is_finite(minimum):visual.position.y=-minimum*SCALE_FACTOR
    _apply_full_resolution_maps(visual)
    animator=_find_animator(visual)
    if animator!=null:
        var clips:=animator.get_animation_list()
        if clips.size()>0:
            var name_to_play:String=clips[0]
            for candidate in clips:
                if candidate.contains("CampfireLoop"):name_to_play=candidate
            var clip:Animation=animator.get_animation(name_to_play)
            if clip!=null:clip.loop_mode=Animation.LOOP_LINEAR
            animator.play(name_to_play)
            # Apply the imported first-frame transforms immediately: flame
            # cards have 0.01 scale in the original animated FBX keyframes.
            animator.advance(0.0)
    _fix_unscaled_flame_cards(visual)
    var shape:=CylinderShape3D.new()
    shape.radius=0.70
    shape.height=0.30
    var collider:=CollisionShape3D.new()
    collider.name="CampfireBaseCollider"
    collider.shape=shape
    collider.position.y=0.15
    add_child(collider)
    light=OmniLight3D.new()
    light.name="WarmFirelight"
    light.light_color=Color("#ff9e4c")
    light.light_energy=1.4
    light.omni_range=5.0
    light.shadow_enabled=false
    light.position=Vector3(0,0.85,0)
    add_child(light)

func _process(delta:float) -> void:
    # Subtle flicker follows active gameplay, not OS time, with no heat/damage.
    if light==null or extinguished:return
    flicker_time+=delta
    var light_delta:=0.13*sin(flicker_time*8.4)+0.07*sin(flicker_time*13.7)
    thaumaturgy_left=maxf(0.0,thaumaturgy_left-delta)
    light.light_energy=1.4+light_delta+(0.7*sin(flicker_time*11.0) if thaumaturgy_left>0.0 else 0.0)

func extinguish()->void:
    extinguished=true
    if is_instance_valid(light):light.hide()
    if is_instance_valid(visual):
        for flame in visual.find_children("fire_part_*","Node3D",true,false):
            flame.hide()

func _fix_unscaled_flame_cards(node:Node) -> void:
    if node is MeshInstance3D and node.name in UNSCALED_FLAME_CARDS:
        # These are the only 3 out of 29 flame cards with source scale=1.
        # The others' source transforms are animated at approximately 0.01.
        # Verified across the full loop: no SCALE tracks target these nodes.
        (node as MeshInstance3D).scale=Vector3.ONE*0.01
    for child in node.get_children():_fix_unscaled_flame_cards(child)

func _find_animator(node:Node) -> AnimationPlayer:
    if node is AnimationPlayer:return node as AnimationPlayer
    for child in node.get_children():
        var found:=_find_animator(child)
        if found!=null:return found
    return null

func _bottom(node:Node3D,local:Transform3D) -> float:
    var combined:Transform3D=local*node.transform
    var lowest:=INF
    # Only the stationary wood mesh defines ground contact. The 29 animated
    # flame cards have large untransformed source-space bounds until the
    # first keyframe sets their 0.01 scale, and must not affect placement.
    if node is MeshInstance3D and node.mesh!=null and node.name=="Campfire":
        var box:AABB=node.get_aabb()
        for idx in range(8):
            lowest=minf(lowest,(combined*box.get_endpoint(idx)).y)
    for child in node.get_children():
        if child is Node3D:lowest=minf(lowest,_bottom(child,combined))
    return lowest

func _apply_full_resolution_maps(node:Node) -> void:
    if node is MeshInstance3D and node.mesh!=null and node.name.to_lower().contains("campfire"):
        var piece:=node as MeshInstance3D
        var source:Material=piece.mesh.surface_get_material(0)
        if source is BaseMaterial3D:
            var material:BaseMaterial3D=(source as BaseMaterial3D).duplicate()
            material.roughness_texture=load("res://assets/campfire/Campfire_MAT_Roughness.jpg")
            material.metallic_texture=load("res://assets/campfire/Campfire_MAT_Metallic.jpg")
            material.ao_enabled=true
            material.ao_texture=load("res://assets/campfire/Campfire_MAT_AO.jpg")
            piece.set_surface_override_material(0,material)
    for child in node.get_children():_apply_full_resolution_maps(child)
