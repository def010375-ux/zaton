class_name MetroText
extends RefCounted

static var english: bool = false

static func t(ru: String, en: String) -> String:
	return en if english else ru
