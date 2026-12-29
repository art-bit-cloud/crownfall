extends Node3D
## Um nó por chefe, filho do corpo. Use tocar(&"nobre_passo", ponto_global).
const DIR := "res://assets/vharog_audio/"
const NOMES := ["nobre_passo_1", "nobre_passo_2", "nobre_passo_3", "rei_passo_1", "rei_passo_2", "rei_passo_3", "aparar", "placas_em_guarda", "giro_no_lodo", "flexao_do_rei", "aviso_da_mare", "queda_da_coroa"]
var banco: Dictionary = {}
var vozes: Array[AudioStreamPlayer3D] = []
var anteriores: Dictionary = {}
var indice := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for nome: String in NOMES:
		banco[nome] = load(DIR + nome + ".wav")
	for i in range(8):
		var voz := AudioStreamPlayer3D.new()
		add_child(voz)
		voz.top_level = true
		voz.unit_size = 5.0
		voz.max_distance = 38.0
		if AudioServer.get_bus_index(&"SFX") >= 0:
			voz.bus = &"SFX"
		vozes.append(voz)

func tocar(evento: StringName, ponto: Vector3, ganho_db := 0.0) -> void:
	var id := String(evento)
	var passo := id == "nobre_passo" or id == "rei_passo"
	if passo:
		var anterior := int(anteriores.get(id, 0))
		var escolha := rng.randi_range(1, 3)
		if escolha == anterior:
			escolha = escolha % 3 + 1
		anteriores[id] = escolha
		id += "_" + str(escolha)
	if not banco.has(id) or vozes.is_empty():
		return
	var voz := vozes[indice]
	indice = (indice + 1) % vozes.size()
	voz.stop()
	voz.global_position = ponto
	voz.stream = banco[id]
	voz.volume_db = ganho_db
	voz.pitch_scale = rng.randf_range(0.97, 1.03) if passo else 1.0
	voz.play()

func parar() -> void:
	for voz in vozes:
		voz.stop()
