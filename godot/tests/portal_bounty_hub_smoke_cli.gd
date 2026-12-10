extends SceneTree
const HUB=preload("res://hub_v1.tscn")
func _fail(s:String)->void:
 printerr("PORTAL_BOUNTY_FAIL ",s)
 quit(1)
func _mesh_under(root:Node)->MeshInstance3D:
 if root is MeshInstance3D:return root as MeshInstance3D
 for c in root.get_children():
  var found:=_mesh_under(c)
  if found:return found
 return null
func _initialize()->void:
 call_deferred("_run")
func _run()->void:
 var hub=HUB.instantiate()
 hub.scenery_only=true
 root.add_child(hub)
 await process_frame
 if not hub.loading_ready:_fail("hub scenery did not finish");return
 if hub.elf_actor==null or hub.elf_actor.name!="VaelithAstralElf":_fail("Vae missing");return
 if hub.elf_actor.position.distance_to(hub.get_node("ArcanePortalNearVaelith").position)>6.0:_fail("portal not near Vae");return
 var board=hub.get_node_or_null("BountyBoardCartographersShrine")
 if board==null or board.position.distance_to(hub.elf_actor.position)>6.0:_fail("bounty board not beside Vae");return
 var portal=hub.get_node_or_null("ArcanePortalNearVaelith")
 if portal==null:_fail("portal root missing");return
 # Generated Eclipsed Wilds style portal, pedestal and notice shrine.
 for part in ["MonolithGatePillar","EtchedBronzeRim","AncientThresholdPlinth","PortalDestinationPedestal","PortalPlatformCollision"]:
  if portal.get_node_or_null(part)==null:_fail("portal part missing: "+part);return
 var pillars:=0
 for child in portal.get_children():
  if child is StaticBody3D and child.name!="PortalPlatformCollision":pillars+=1
 if pillars!=2:_fail("portal pillar colliders: "+str(pillars));return
 if hub.portal_pedestal==null or hub.portal_pedestal.get_node_or_null("PedestalCollider")==null:_fail("pedestal or its collision missing");return
 var board_collision=board.get_node_or_null("BountyBoardCollision") as StaticBody3D
 if board_collision==null or board_collision.get_child_count()==0:_fail("bounty board collision missing");return
 if board.find_child("BountyNotice*",true,false)==null or board.find_child("BoardMonolithPost*",true,false)==null:_fail("matching bounty board not built");return
 if hub.portal_off_model==null or hub.portal_on_model==null:_fail("both portal states missing");return
 if not hub.portal_off_model.visible or hub.portal_on_model.visible or hub.portal_active:_fail("portal does not default to OFF");return
 if hub.portal_on_model.get_node_or_null("FlowingPortalMembrane")==null:_fail("ON state has no swirl membrane");return
 hub.set_portal_active(true)
 if hub.portal_off_model.visible or not hub.portal_on_model.visible or not hub.portal_active:_fail("portal ON switch failed");return
 hub.set_portal_active(false)
 if not hub.portal_off_model.visible or hub.portal_on_model.visible or hub.portal_active:_fail("portal OFF switch failed");return
 # Travel needs a pass through the ring, not a step onto the platform.
 var L=preload("res://procedural_expedition_landmarks.gd")
 if not L.crossed_portal(Vector3(0,0.6,1.0),Vector3(0,0.6,-1.0)):_fail("walking through the ring not detected");return
 if L.crossed_portal(Vector3(3.6,0.6,1.0),Vector3(3.6,0.6,-1.0)):_fail("passing outside the pillars counted as travel");return
 if L.crossed_portal(Vector3(0,0.6,3.0),Vector3(0,0.6,0.5)):_fail("stepping onto the platform counted as travel");return
 print("PORTAL_BOUNTY_PASS vae=",hub.elf_actor.position," portal=",hub.get_node("ArcanePortalNearVaelith").position," bounty=",board.position)
 quit(0)
