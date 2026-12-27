extends SceneTree

## Headless shader compilation check for all .gdshader files in res://assets/shaders/
## Run: godot --headless --path . --script res://tests/compile_shaders.gd

func _initialize() -> void:
	var paths := _find("res://assets/shaders", "gdshader")
	for path in paths:
		print("[SHADER] compiling ", path)
		var shader := load(path) as Shader
		if shader == null:
			push_error("SHADER LOAD FAILED: " + path)
			quit(1)
			return
		var uniforms := shader.get_shader_uniform_list()
		print("  -> OK (%d uniforms)" % uniforms.size())
	print("[SHADER CHECK DONE] Compiled %d shaders cleanly." % paths.size())
	quit(0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		return found
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find(dir.path_join(sub), ext))
	return found
