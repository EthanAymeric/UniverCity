extends Control

## Scène principale du jeu lancée par le bouton "Jouer"
@export_file("*.tscn") var game_scene_path: String = "res://Scenes/scene1.tscn"

@onready var menu_panel: PanelContainer = $MenuPanel
@onready var start_button: TextureButton = $StartBtn
@onready var licence_button: TextureButton = $LicenceBtn
@onready var exit_button: TextureButton = $ExitBtn
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var licence_popup: Control = $MentionPopup

var _is_transitioning: bool = false


func _ready() -> void:
	if start_button and not start_button.pressed.is_connected(_on_start_btn_pressed):
		start_button.pressed.connect(_on_start_btn_pressed)
	if licence_button and not licence_button.pressed.is_connected(_on_licence_btn_pressed):
		licence_button.pressed.connect(_on_licence_btn_pressed)
	if exit_button and not exit_button.pressed.is_connected(_on_exit_btn_pressed):
		exit_button.pressed.connect(_on_exit_btn_pressed)

	_play_intro_animation()


func _play_intro_animation() -> void:
	if not menu_panel:
		return
	menu_panel.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(menu_panel, "modulate:a", 1.0, 0.45)


func _load_game_scene() -> void:
	var err: Error = get_tree().change_scene_to_file(game_scene_path)
	if err != OK:
		push_error("Impossible de charger la scène du jeu : %s (erreur %d)" % [game_scene_path, err])
		_is_transitioning = false
		if fade_overlay:
			fade_overlay.color.a = 0.0


func _on_start_btn_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	if not fade_overlay:
		_load_game_scene()
		return

	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(fade_overlay, "color:a", 1.0, 0.28)
	tween.tween_callback(_load_game_scene)


func _on_exit_btn_pressed() -> void:
	get_tree().quit()


func _on_licence_btn_pressed() -> void:
	if licence_popup:
		licence_popup.show()


func _on_quit_btn_pressed() -> void:
	if licence_popup:
		licence_popup.hide()
