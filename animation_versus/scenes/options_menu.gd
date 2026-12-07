extends Control

@onready var save_manager: SaveManager = SaveManager
@onready var back_button: Button = $BackButton

# Video
@onready var fullscreen_check: CheckButton = $TabsContainer/VideoTab/FullscreenCheck
@onready var vsync_check: CheckButton = $TabsContainer/VideoTab/VSyncCheck
@onready var resolution_option: OptionButton = $TabsContainer/VideoTab/ResolutionOption

# Audio
@onready var master_slider: HSlider = $TabsContainer/AudioTab/MasterSlider
@onready var music_slider: HSlider = $TabsContainer/AudioTab/MusicSlider
@onready var sfx_slider: HSlider = $TabsContainer/AudioTab/SFXSlider

# Gameplay
@onready var hitstop_check: CheckButton = $TabsContainer/GameplayTab/HitStopCheck
@onready var screenshake_slider: HSlider = $TabsContainer/GameplayTab/ScreenShakeSlider
@onready var inputbuffer_slider: HSlider = $TabsContainer/GameplayTab/InputBufferSlider

# Accessibility
@onready var reduceshake_slider: HSlider = $TabsContainer/AccessibilityTab/ReduceShakeSlider
@onready var reduceflash_check: CheckButton = $TabsContainer/AccessibilityTab/ReduceFlashCheck
@onready var colorblind_option: OptionButton = $TabsContainer/AccessibilityTab/ColorblindOption
@onready var autoblock_check: CheckButton = $TabsContainer/AccessibilityTab/AutoBlockCheck
@onready var simplified_check: CheckButton = $TabsContainer/AccessibilityTab/SimplifiedControlsCheck

# Controls
@onready var rebind_button: Button = $TabsContainer/ControlsTab/RebindButton

func _ready() -> void:
	_setup_ui()
	_load_settings()
	_connect_signals()

func _setup_ui() -> void:
	# Resolution options
	resolution_option.add_item("1280x720")
	resolution_option.add_item("1920x1080")
	resolution_option.add_item("2560x1440")
	resolution_option.add_item("3840x2160")
	
	# Colorblind options
	colorblind_option.add_item("None")
	colorblind_option.add_item("Protanopia")
	colorblind_option.add_item("Deuteranopia")
	colorblind_option.add_item("Tritanopia")
	
	back_button.pressed.connect(_on_back_pressed)
	rebind_button.pressed.connect(_on_rebind_pressed)

func _connect_signals() -> void:
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vsync_check.toggled.connect(_on_vsync_toggled)
	resolution_option.item_selected.connect(_on_resolution_changed)
	
	master_slider.value_changed.connect(_on_master_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	
	hitstop_check.toggled.connect(_on_hitstop_toggled)
	screenshake_slider.value_changed.connect(_on_screenshake_changed)
	inputbuffer_slider.value_changed.connect(_on_inputbuffer_changed)
	
	reduceshake_slider.value_changed.connect(_on_reduceshake_changed)
	reduceflash_check.toggled.connect(_on_reduceflash_toggled)
	colorblind_option.item_selected.connect(_on_colorblind_changed)
	autoblock_check.toggled.connect(_on_autoblock_toggled)
	simplified_check.toggled.connect(_on_simplified_toggled)

func _load_settings() -> void:
	# Video
	fullscreen_check.button_pressed = save_manager.get_setting("video", "fullscreen", true)
	vsync_check.button_pressed = save_manager.get_setting("video", "vsync", true)
	var res = save_manager.get_setting("video", "resolution", Vector2(1280, 720))
	var res_index = _get_resolution_index(res)
	resolution_option.selected = res_index
	
	# Audio
	master_slider.value = save_manager.get_setting("audio", "master_volume", 0.0)
	music_slider.value = save_manager.get_setting("audio", "music_volume", 0.0)
	sfx_slider.value = save_manager.get_setting("audio", "sfx_volume", 0.0)
	
	# Gameplay
	hitstop_check.button_pressed = save_manager.get_setting("gameplay", "hit_stop_enabled", true)
	screenshake_slider.value = save_manager.get_setting("gameplay", "screen_shake_intensity", 1.0)
	inputbuffer_slider.value = save_manager.get_setting("gameplay", "input_buffer_frames", 8)
	
	# Accessibility
	reduceshake_slider.value = save_manager.get_setting("accessibility", "reduce_screen_shake", 0.0)
	reduceflash_check.button_pressed = save_manager.get_setting("accessibility", "reduce_flashing", false)
	colorblind_option.selected = _get_colorblind_index(save_manager.get_setting("accessibility", "colorblind_mode", "none"))
	autoblock_check.button_pressed = save_manager.get_setting("accessibility", "auto_block", false)
	simplified_check.button_pressed = save_manager.get_setting("accessibility", "simplified_controls", false)

func _get_resolution_index(res: Vector2) -> int:
	match res:
		Vector2(1280, 720): return 0
		Vector2(1920, 1080): return 1
		Vector2(2560, 1440): return 2
		Vector2(3840, 2160): return 3
		_: return 0

func _get_colorblind_index(mode: String) -> int:
	match mode:
		"none": return 0
		"protanopia": return 1
		"deuteranopia": return 2
		"tritanopia": return 3
		_: return 0

# Video callbacks
func _on_fullscreen_toggled(pressed: bool) -> void:
	save_manager.set_setting("video", "fullscreen", pressed)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED)

func _on_vsync_toggled(pressed: bool) -> void:
	save_manager.set_setting("video", "vsync", pressed)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pressed else DisplayServer.VSYNC_DISABLED)

func _on_resolution_changed(index: int) -> void:
	var resolutions = [
		Vector2(1280, 720),
		Vector2(1920, 1080),
		Vector2(2560, 1440),
		Vector2(3840, 2160)
	]
	var res = resolutions[index]
	save_manager.set_setting("video", "resolution", res)
	DisplayServer.window_set_size(res)

# Audio callbacks
func _on_master_volume_changed(value: float) -> void:
	save_manager.set_setting("audio", "master_volume", value)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), value)

func _on_music_volume_changed(value: float) -> void:
	save_manager.set_setting("audio", "music_volume", value)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), value)

func _on_sfx_volume_changed(value: float) -> void:
	save_manager.set_setting("audio", "sfx_volume", value)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), value)

# Gameplay callbacks
func _on_hitstop_toggled(pressed: bool) -> void:
	save_manager.set_setting("gameplay", "hit_stop_enabled", pressed)

func _on_screenshake_changed(value: float) -> void:
	save_manager.set_setting("gameplay", "screen_shake_intensity", value)

func _on_inputbuffer_changed(value: float) -> void:
	save_manager.set_setting("gameplay", "input_buffer_frames", int(value))
	InputManager.buffer_window = int(value)

# Accessibility callbacks
func _on_reduceshake_changed(value: float) -> void:
	save_manager.set_setting("accessibility", "reduce_screen_shake", value)

func _on_reduceflash_toggled(pressed: bool) -> void:
	save_manager.set_setting("accessibility", "reduce_flashing", pressed)

func _on_colorblind_changed(index: int) -> void:
	var modes = ["none", "protanopia", "deuteranopia", "tritanopia"]
	save_manager.set_setting("accessibility", "colorblind_mode", modes[index])

func _on_autoblock_toggled(pressed: bool) -> void:
	save_manager.set_setting("accessibility", "auto_block", pressed)

func _on_simplified_toggled(pressed: bool) -> void:
	save_manager.set_setting("accessibility", "simplified_controls", pressed)

# Controls
func _on_rebind_pressed() -> void:
	# Open rebind dialog
	get_tree().change_scene_to_file("res://scenes/rebind_menu.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
