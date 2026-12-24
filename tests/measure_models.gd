extends SceneTree
# Prints real-world bounds and triangle counts of every imported model.
func _init() -> void:
	for dir in DirAccess.get_directories_at("res://assets/models"):
		var packed: PackedScene = load("res://assets/models/%s/%s.gltf" % [dir, dir])
		if packed == null:
			print(dir, " FAILED TO LOAD")
			continue
		var root: Node3D = packed.instantiate()
		var box := AABB()
		var tris := 0
		var first := true
		var names: Array[String] = []
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY
			var n: Node = mi
			while n is Node3D:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			var b := xf * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
			names.append(String(mi.name))
			for s in mi.mesh.get_surface_count():
				var idx = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
				if idx != null:
					tris += idx.size() / 3
		print("%s pos=%s size=%s tris=%d meshes=%s" % [dir, box.position, box.size, tris, names])
		root.free()
	quit()
