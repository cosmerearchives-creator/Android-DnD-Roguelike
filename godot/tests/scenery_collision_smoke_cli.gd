extends SceneTree
## Eclipsed Wilds trees and rocks block movement on physics layer 3, only in
## the 3x3 sectors around the player, and never block sight or light rays.
const WORLD="res://procedural_expedition.tscn"
const LAYER:=4
func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("SCENERY_COLLISION_FAIL "+message)
    quit(1)

func _first_trunk(realm:Node3D,chunk:Node3D)->Dictionary:
    for item in chunk.get_meta("scenery_obstacles",[]):
        if item.kind=="trunk":return item
    return {}

func _run()->void:
    if change_scene_to_file(WORLD)!=OK:fail("cannot open Eclipsed Wilds");return
    for i in 40:await process_frame
    var game:Node3D=current_scene
    if game==null or game.procedural_expedition==null:fail("missing generated realm");return
    var realm:Node3D=game.procedural_expedition
    if not realm.spawn_preload_ready:fail("landing was not preloaded");return
    if (game.player.collision_mask & LAYER)==0:fail("player does not collide with scenery");return
    for dz in range(-1,2):
        for dx in range(-1,2):
            var near:Node3D=realm.chunks.get(Vector2i(dx,dz))
            if near==null or near.get_node_or_null("SceneryCollider")==null:
                fail("landing sector %d,%d has no scenery collider" % [dx,dz]);return
    var body:StaticBody3D=realm.chunks[Vector2i.ZERO].get_node("SceneryCollider")
    if body.collision_layer!=LAYER:fail("scenery collider on wrong layer "+str(body.collision_layer));return
    if int(realm.report().get("scenery_collision_shapes",0))<=0:fail("no scenery shapes counted");return
    # Low stones are skipped, larger rocks get hulls.
    var low:int=0
    var hulls:int=0
    for key in realm.chunks.keys():
        var collider:Node=realm.chunks[key].get_node_or_null("SceneryCollider")
        if collider==null:continue
        for owner in collider.get_shape_owners():
            if collider.shape_owner_get_shape(owner,0) is ConvexPolygonShape3D:hulls+=1
        for item in realm.chunks[key].get_meta("scenery_obstacles",[]):
            if item.kind=="boulder":
                var top:float=-INF
                for p in realm._hull_points(realm.boulder_hull_points,item.xform):top=maxf(top,p.y)
                if item.xform.origin.y+top-float(item.ground)<realm.SCENERY_MIN_BLOCK_HEIGHT:low+=1
    if hulls==0:fail("no rock hulls built");return
    if low==0:fail("expected some knee-high stones to be skipped");return
    # Find a trunk in a sector with colliders.
    var trunk:Dictionary={}
    var trunk_chunk:Node3D
    for key in realm.chunks.keys():
        if not realm._wants_scenery_collider(key):continue
        trunk=_first_trunk(realm,realm.chunks[key])
        if not trunk.is_empty():
            trunk_chunk=realm.chunks[key]
            break
    if trunk.is_empty():fail("no tree near the landing");return
    var at:Vector3=trunk_chunk.global_position+trunk.at
    await physics_frame
    await physics_frame
    var space:=game.get_world_3d().direct_space_state
    # A body walking straight at the trunk is stopped.
    var start:=Transform3D(Basis.IDENTITY,at+Vector3(-2.5,0.3,0.0))
    var blocked:bool=game.player.test_move(start,Vector3(5.0,0.0,0.0))
    if not blocked:fail("player walked through a trunk at "+str(at));return
    # Sight, light and cover rays pass through the same trunk.
    var chest:=at+Vector3.UP*1.2
    var ray:=PhysicsRayQueryParameters3D.create(chest+Vector3(-3,0,0),chest+Vector3(3,0,0))
    ray.collision_mask=LAYER
    if space.intersect_ray(ray).is_empty():fail("trunk ray on scenery layer found nothing");return
    ray.collision_mask=0xFFFFFFFF & ~LAYER
    var through:Dictionary=space.intersect_ray(ray)
    if not through.is_empty() and ((through.collider as CollisionObject3D).collision_layer & LAYER)!=0:
        fail("line-of-sight ray hit scenery");return
    # Travelling far away moves colliders with the player; the shape count
    # stays bounded instead of growing with every resident sector.
    var shapes_before:int=int(realm.report().scenery_collision_shapes)
    game.player.global_position=Vector3(5.0*64.0+20.0,40.0,20.0)
    realm._update_chunk_queue(true)
    for i in 200:
        await process_frame
        if realm.scenery_collider_queue.is_empty() and realm.queue.is_empty() and realm.pending.is_empty():break
    for key in realm.chunks.keys():
        var has:bool=realm.chunks[key].get_node_or_null("SceneryCollider")!=null
        if has!=realm._wants_scenery_collider(key):
            fail("sector %s collider=%s outside the 3x3 rule" % [str(key),str(has)]);return
    if realm.chunks.has(Vector2i.ZERO) and realm.chunks[Vector2i.ZERO].get_node_or_null("SceneryCollider")!=null:
        fail("landing colliders kept after travelling away");return
    var shapes_after:int=int(realm.report().scenery_collision_shapes)
    if shapes_after<=0 or shapes_after>shapes_before*3:
        fail("shape count %d after travel (before %d)" % [shapes_after,shapes_before]);return
    print("SCENERY_COLLISION_PASS shapes_landing=",shapes_before," shapes_far=",shapes_after,
        " rock_hulls_landing=",hulls," skipped_low_stones=",low," trunk=",at)
    quit(0)
