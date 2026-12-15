extends RefCounted
# Stores only local gameplay settings and aggregate progress. No personal data.
const PATH = "user://progress.cfg"
const BACKUP = "user://progress.backup.cfg"
const TMP = "user://progress.tmp.cfg"

static func load_state() -> Dictionary:
	var cfg = ConfigFile.new()
	if cfg.load(PATH) != OK and cfg.load(BACKUP) != OK:
		return {}
	var limit = int(cfg.get_value("session", "limit", 15))
	if not limit in [0, 5, 10, 15, 20]:
		limit = 15
	var counts = cfg.get_value("progress", "completed", {})
	var levels = cfg.get_value("progress", "levels", {})
	return {"elapsed": clampf(float(cfg.get_value("session", "elapsed", 0.0)), 0.0, 86400.0), "limit": limit, "mute": bool(cfg.get_value("session", "mute", false)), "completed": counts if counts is Dictionary else {}, "levels": levels if levels is Dictionary else {}}

static func save_state(state: Dictionary) -> Error:
	var cfg = ConfigFile.new()
	cfg.set_value("session", "elapsed", state.get("elapsed", 0.0))
	cfg.set_value("session", "limit", state.get("limit", 15))
	cfg.set_value("session", "mute", state.get("mute", false))
	cfg.set_value("progress", "completed", state.get("completed", {}))
	cfg.set_value("progress", "levels", state.get("levels", {}))
	var err = cfg.save(TMP)
	if err != OK:
		return err
	if FileAccess.file_exists(PATH):
		var old = ConfigFile.new()
		if old.load(PATH) == OK:
			old.save(BACKUP)
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP), ProjectSettings.globalize_path(PATH))
	return err
