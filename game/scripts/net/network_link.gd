class_name NetworkLink
extends Node

## Capa de transporte sobre ENet. Solo mueve bytes: no interpreta comandos ni
## toca el estado. Así el mismo núcleo de sincronización sirve para LAN, para
## internet y para las pruebas con clientes simulados.

signal packet_received(peer_id: int, bytes: PackedByteArray)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal connection_failed

const DEFAULT_PORT: int = 27015
const MAX_CLIENTS: int = 7

var is_server: bool = false
var local_peer_id: int = 0
var port: int = DEFAULT_PORT


func host(p_port: int = DEFAULT_PORT, max_clients: int = MAX_CLIENTS) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(p_port, clampi(max_clients, 1, MAX_CLIENTS))
	if error != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_server = true
	port = p_port
	local_peer_id = multiplayer.get_unique_id()
	_connect_signals()
	return true


func join(address: String, p_port: int = DEFAULT_PORT) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, p_port)
	if error != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_server = false
	port = p_port
	local_peer_id = multiplayer.get_unique_id()
	_connect_signals()
	return true


func _connect_signals() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)


func close() -> void:
	var peer := multiplayer.multiplayer_peer
	if peer != null and peer is ENetMultiplayerPeer:
		(peer as ENetMultiplayerPeer).close()
	multiplayer.multiplayer_peer = null


func send_to_peer(peer_id: int, bytes: PackedByteArray) -> void:
	if multiplayer.multiplayer_peer == null:
		return
	if is_server:
		rpc_id(peer_id, "_receive_packet", bytes)
	else:
		# Un cliente solo habla con el anfitrión, que es el árbitro de la sala.
		rpc_id(1, "_receive_packet", bytes)


func broadcast(bytes: PackedByteArray) -> void:
	if multiplayer.multiplayer_peer == null or not is_server:
		return
	for peer_id: int in multiplayer.get_peers():
		rpc_id(peer_id, "_receive_packet", bytes)


@rpc("any_peer", "call_remote", "reliable")
func _receive_packet(bytes: PackedByteArray) -> void:
	# Los comandos y los hashes van por canal fiable: perder un lote bloquearía
	# el tick, y los hashes perdidos ocultarían una desincronización.
	packet_received.emit(multiplayer.get_remote_sender_id(), bytes)


func _on_peer_connected(peer_id: int) -> void:
	peer_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	peer_disconnected.emit(peer_id)


func _on_connected_to_server() -> void:
	local_peer_id = multiplayer.get_unique_id()
	peer_connected.emit(1)


func _on_connection_failed() -> void:
	connection_failed.emit()
