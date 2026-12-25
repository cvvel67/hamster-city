class_name SaveFile
extends RefCounted
## Crash-safe storage for one dictionary.
##
## File layout: "HAMS", u32 format, u32 length, 32 byte SHA-256, zstd-compressed var_to_bytes payload.
## Writing goes to <path>.tmp, is read back and verified, then the old file becomes <path>.bak and the
## new one takes its place. Whatever moment the power goes out, at least one complete file is left;
## reading picks the valid copy with the highest sequence number.

const MAGIC := 0x534D4148
const FORMAT := 1

var path: String
var seq := 0
var last_error := ""


func _init(p: String) -> void:
	path = p


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + ".tmp")


func write(d: Dictionary) -> bool:
	last_error = ""
	seq += 1
	var body := var_to_bytes({seq = seq, data = d})
	var raw := body.size()
	body = body.compress(FileAccess.COMPRESSION_ZSTD)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return _fail("open %s" % error_string(FileAccess.get_open_error()))
	f.store_32(MAGIC)
	f.store_32(FORMAT)
	f.store_32(raw)
	f.store_buffer(_sum(body))
	f.store_buffer(body)
	f.flush()
	var bad := f.get_error() != OK
	f.close()
	if bad:
		return _fail("write")
	if _read(path + ".tmp").is_empty():
		return _fail("verify")
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return _fail("dir")
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			dir.remove(path + ".bak")
		if dir.rename(path, path + ".bak") != OK:
			return _fail("backup")
	if dir.rename(path + ".tmp", path) != OK:
		return _fail("rename")
	return true


func _fail(why: String) -> bool:
	last_error = why
	push_warning("Save failed: " + why)
	return false


## Newest complete copy, or {} when there is none.
func read() -> Dictionary:
	var best := {}
	for p: String in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var d := _read(p)
		if d.is_empty():
			# keep the damaged file for diagnosis instead of overwriting it
			DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(path + ".broken"))
		elif best.is_empty() or int(d.seq) > int(best.seq):
			best = d
	if best.is_empty():
		return {}
	seq = int(best.seq)
	return best.data


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish()


static func _read(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() < 45:
		return {}
	if f.get_32() != MAGIC or f.get_32() != FORMAT:
		return {}
	var raw := f.get_32()
	if raw <= 0 or raw > 64_000_000:
		return {}
	var sum := f.get_buffer(32)
	var body := f.get_buffer(f.get_length() - f.get_position())
	if _sum(body) != sum:
		return {}
	body = body.decompress(raw, FileAccess.COMPRESSION_ZSTD)
	if body.size() != raw:
		return {}
	var v: Variant = bytes_to_var(body)
	return v if v is Dictionary and v.has("data") and v.data is Dictionary else {}


## Starting over never destroys the old town, it is kept next to the new one.
func retire() -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ext), ProjectSettings.globalize_path(path + ext + ".old"))
	seq = 0
