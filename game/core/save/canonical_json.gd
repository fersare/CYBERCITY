class_name CanonicalJson
extends RefCounted


static func stringify(value: Variant) -> String:
	match typeof(value):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_INT:
			return str(value)
		TYPE_FLOAT:
			var number: float = value
			if not is_finite(number):
				push_error("CanonicalJson cannot serialize a non-finite number")
				return "null"
			if number == floorf(number) and absf(number) <= 9007199254740991.0:
				return str(int(number))
			return JSON.stringify(number)
		TYPE_STRING:
			return JSON.stringify(value)
		TYPE_ARRAY:
			var array_parts: PackedStringArray = []
			for item: Variant in value:
				array_parts.append(stringify(item))
			return "[" + ",".join(array_parts) + "]"
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value
			var keys: Array[String] = []
			for key: Variant in dictionary.keys():
				keys.append(str(key))
			keys.sort()
			var dictionary_parts: PackedStringArray = []
			for key: String in keys:
				dictionary_parts.append(JSON.stringify(key) + ":" + stringify(dictionary[key]))
			return "{" + ",".join(dictionary_parts) + "}"
		_:
			push_error("CanonicalJson cannot serialize type %s" % type_string(typeof(value)))
			return "null"


static func checksum(value: Variant) -> String:
	var context := HashingContext.new()
	var start_error: Error = context.start(HashingContext.HASH_SHA256)
	if start_error != OK:
		return ""
	context.update(stringify(value).to_utf8_buffer())
	return "sha256:" + context.finish().hex_encode()
