class_name DataLocalization
extends RefCounted

static func text(key: String, fallback: String = "") -> String:
	var translated: String = TranslationServer.translate(key)
	if translated == key or translated.strip_edges().is_empty():
		return fallback
	return translated


static func resource_text(prefix: String, resource_id: StringName, field: String, fallback: String = "") -> String:
	var clean_id: String = String(resource_id).strip_edges().to_upper()
	var key: String = "DATA_%s_%s_%s" % [prefix, clean_id, field.to_upper()]
	return text(key, fallback)


static func file_text(prefix: String, resource_path: String, field: String, fallback: String = "") -> String:
	var file_id: String = resource_path.get_file().get_basename().to_upper()
	var key: String = "DATA_%s_%s_%s" % [prefix, file_id, field.to_upper()]
	return text(key, fallback)
