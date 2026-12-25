extends SceneTree

func _initialize() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("1")
	print("bridge_ok")
	quit()
