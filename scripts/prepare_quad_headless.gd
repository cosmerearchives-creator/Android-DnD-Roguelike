extends SceneTree

# Inspectable preparation step for the two approved source bodies.
# Only triangle indices change. The original GLBs and all skin data are retained.
const CUT_HEIGHT := {"female": 1.450, "male": 1.475}

func _initialize() -> void:
    var failed := false
    for variant: String in CUT_HEIGHT:
        failed = not _prepare(variant, CUT_HEIGHT[variant]) or failed
    quit(int(failed))

func _prepare(variant: String, cut: float) -> bool:
    var path := "res://assets/%s_topology_quad.glb" % variant
    var model := (load(path) as PackedScene).instantiate()
    var original := (model.find_child("Mesh0", true, false) as MeshInstance3D).mesh as ArrayMesh
    var headless := ArrayMesh.new()
    var discarded := {}
    var retained := {}
    for surface in original.get_surface_count():
        var arrays := original.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        var kept := PackedInt32Array()
        for i in range(0, triangles.size(), 3):
            var a := triangles[i]
            var b := triangles[i + 1]
            var c := triangles[i + 2]
            var keep := maxf(vertices[a].y, maxf(vertices[b].y, vertices[c].y)) < cut
            if keep:
                kept.append(a)
                kept.append(b)
                kept.append(c)
            var points := retained if keep else discarded
            points[vertices[a]] = true
            points[vertices[b]] = true
            points[vertices[c]] = true
        if kept.is_empty() or kept.size() >= triangles.size():
            model.free()
            return false
        arrays[Mesh.ARRAY_INDEX] = kept
        var flags: int = original.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
        headless.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
        headless.surface_set_material(surface, original.surface_get_material(surface))
        print(variant, " body triangles: ", triangles.size() / 3, " -> ", kept.size() / 3)
    var bounds := AABB()
    var seam_points := 0
    for point: Vector3 in retained:
        if not discarded.has(point): continue
        bounds = AABB(point, Vector3.ZERO) if seam_points == 0 else bounds.expand(point)
        seam_points += 1
    model.free()
    if seam_points < 8 or bounds.size.x > 0.19 or bounds.size.y > 0.05:
        push_error("Unexpected neck boundary for " + variant + ": " + str(bounds))
        return false
    var center := bounds.get_center()
    print(variant, " opening bounds: ", bounds)
    headless.set_meta("neck_center", center)
    return ResourceSaver.save(headless, "res://assets/appearance/heads/%s_quad_headless.res" % variant) == OK
