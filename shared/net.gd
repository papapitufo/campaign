class_name Net
extends Node
# All network messages in one place. `owner_obj` is the Server or the Client game.
var owner_obj: Object

@rpc("any_peer", "call_remote", "reliable")
func c_join(title: String, version: int, look: int, paint: int) -> void:
	if multiplayer.is_server(): owner_obj.on_join(multiplayer.get_remote_sender_id(), title, version, look, paint)

@rpc("any_peer", "call_remote", "reliable")
func c_ready(round_no: int) -> void:
	if multiplayer.is_server(): owner_obj.on_ready(multiplayer.get_remote_sender_id(), round_no)

@rpc("any_peer", "call_remote", "unreliable", 1)
func c_input(data: PackedFloat32Array) -> void:
	if multiplayer.is_server(): owner_obj.on_input(multiplayer.get_remote_sender_id(), data)

@rpc("authority", "call_remote", "reliable")
func s_event(kind: String, data: Array) -> void:
	owner_obj.on_event(kind, data)

@rpc("authority", "call_remote", "unreliable", 2)
func s_fx(pid: int, gun: int, dir: Vector3) -> void:
	owner_obj.on_fx(pid, gun, dir)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func s_snap(data: PackedFloat32Array) -> void:
	owner_obj.on_snap(data)
