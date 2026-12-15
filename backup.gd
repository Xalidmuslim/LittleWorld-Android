extends RefCounted
# Offline ZIP backups. Never extracts arbitrary paths and never overwrites gallery entries.
const MAX_ARCHIVE = 48*1024*1024
const MAX_ENTRY = 5*1024*1024
const MAX_COUNT = 104
const ZONES = ["home","farm","shapes","garden","puzzle","paint","memory","pet"]

static func backup(path: String) -> Error:
	var files = ["progress.cfg"]
	if FileAccess.file_exists("user://drawing.png"):
		files.append("drawing.png")
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://gallery")):
		for name in DirAccess.get_files_at("user://gallery"):
			if name.ends_with(".png"):
				files.append("gallery/"+name)
	if files.size() > MAX_COUNT:
		return ERR_OUT_OF_MEMORY
	var pack = ZIPPacker.new()
	var temp = path+".tmp"
	var err = pack.open(temp)
	if err != OK:
		return err
	for name in files:
		var data = FileAccess.get_file_as_bytes("user://"+name)
		if data.is_empty() or data.size()>MAX_ENTRY:
			pack.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
			return ERR_INVALID_DATA
		err = pack.start_file(name)
		if err == OK:
			err = pack.write_file(data)
		if err == OK:
			err = pack.close_file()
		if err != OK:
			pack.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
			return err
	err = pack.close()
	if err != OK:
		return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))

static func bounded_zip(bytes: PackedByteArray) -> bool:
	# Validate central directory before asking ZIPReader to inflate files.
	if bytes.size()<22 or bytes.size()>MAX_ARCHIVE:
		return false
	var end = -1
	for i in range(bytes.size()-22,maxi(-1,bytes.size()-65558),-1):
		if bytes.decode_u32(i)==0x06054b50 and i+22+bytes.decode_u16(i+20)==bytes.size():
			end = i
			break
	if end < 0:
		return false
	if bytes.decode_u16(end+4)!=0 or bytes.decode_u16(end+6)!=0:
		return false
	var count = bytes.decode_u16(end+10)
	if count<1 or count>MAX_COUNT or bytes.decode_u16(end+8)!=count:
		return false
	var offset = bytes.decode_u32(end+16)
	var central_size = bytes.decode_u32(end+12)
	if offset+central_size!=end:
		return false
	var total = 0
	var at = offset
	for i in range(count):
		if at+46>end or bytes.decode_u32(at)!=0x02014b50:
			return false
		var flags = bytes.decode_u16(at+8)
		var method = bytes.decode_u16(at+10)
		var compressed = bytes.decode_u32(at+20)
		var uncompressed = bytes.decode_u32(at+24)
		if (flags&1)!=0 or not method in [0,8] or compressed>MAX_ENTRY or uncompressed>MAX_ENTRY:
			return false
		total += uncompressed
		if total>MAX_ARCHIVE:
			return false
		at += 46+bytes.decode_u16(at+28)+bytes.decode_u16(at+30)+bytes.decode_u16(at+32)
	return at == end

static func png_valid(data: PackedByteArray) -> bool:
	if data.size()<33 or data.size()>MAX_ENTRY:
		return false
	if data[0]!=137 or data[1]!=80 or data[2]!=78 or data[3]!=71:
		return false
	var width = (int(data[16])<<24)|(int(data[17])<<16)|(int(data[18])<<8)|int(data[19])
	var height = (int(data[20])<<24)|(int(data[21])<<16)|(int(data[22])<<8)|int(data[23])
	if width<1 or width>2048 or height<1 or height>2048:
		return false
	var image = Image.new()
	return image.load_png_from_buffer(data)==OK and not image.is_empty()

static func parse_progress(data: PackedByteArray) -> Dictionary:
	if data.size()>65536:
		return {}
	var cfg = ConfigFile.new()
	if cfg.parse(data.get_string_from_utf8())!=OK:
		return {}
	if not cfg.has_section_key("session","elapsed") or not cfg.has_section_key("session","limit"):
		return {}
	var elapsed = cfg.get_value("session","elapsed")
	var limit = cfg.get_value("session","limit")
	var mute = cfg.get_value("session","mute",false)
	if not (elapsed is float or elapsed is int) or not is_finite(float(elapsed)) or not limit is int or not limit in [0,5,10,15,20] or not mute is bool:
		return {}
	var completed = {}
	var levels = {}
	var raw_counts = cfg.get_value("progress","completed",{})
	var raw_levels = cfg.get_value("progress","levels",{})
	if not raw_counts is Dictionary or not raw_levels is Dictionary:
		return {}
	for id in ZONES:
		var count = raw_counts.get(id,0)
		var level = raw_levels.get(id,0)
		if count is int:
			completed[id]=clampi(count,0,999)
		if level is int:
			levels[id]=clampi(level,0,2)
	return {"elapsed":clampf(float(elapsed),0.0,86400.0),"limit":limit,"mute":mute,"completed":completed,"levels":levels}

static func restore(path: String) -> Dictionary:
	var f = FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_ARCHIVE:
		return {"error":ERR_INVALID_DATA}
	var bytes = f.get_buffer(f.get_length())
	f.close()
	if not bounded_zip(bytes):
		return {"error":ERR_INVALID_DATA}
	var zip = ZIPReader.new()
	if zip.open(path)!=OK:
		return {"error":ERR_INVALID_DATA}
	var names = zip.get_files()
	if not names.has("progress.cfg") or names.size()>MAX_COUNT:
		zip.close()
		return {"error":ERR_INVALID_DATA}
	var state = parse_progress(zip.read_file("progress.cfg"))
	if state.is_empty():
		zip.close()
		return {"error":ERR_INVALID_DATA}
	var images = {}
	for name in names:
		if name=="progress.cfg":
			continue
		if name!="drawing.png" and (not name.begins_with("gallery/") or name.get_file()!=name.substr(8) or not name.ends_with(".png") or name.contains("..") or name.contains("\\")):
			zip.close()
			return {"error":ERR_INVALID_DATA}
		var data = zip.read_file(name)
		if not png_valid(data):
			zip.close()
			return {"error":ERR_INVALID_DATA}
		images[name]=data
	zip.close()
	var folder = "user://gallery"
	var err = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if err!=OK:
		return {"error":err}
	for name in images:
		var data: PackedByteArray = images[name]
		var dest = "user://"+name
		if FileAccess.file_exists(dest):
			if FileAccess.get_file_as_bytes(dest)==data:
				continue
			dest = folder+"/import_"+data.hex_encode().left(16)+"_"+str(Time.get_ticks_usec())+".png"
		if name=="drawing.png" and FileAccess.file_exists("user://drawing.png"):
			dest = folder+"/drawing_"+str(Time.get_ticks_usec())+".png"
		var file = FileAccess.open(dest+".tmp",FileAccess.WRITE)
		if file==null:
			return {"error":FileAccess.get_open_error()}
		file.store_buffer(data)
		file.flush()
		file.close()
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(dest+".tmp"),ProjectSettings.globalize_path(dest))
		if err!=OK:
			return {"error":err}
	return {"error":OK,"state":state}
