## A named set of clothing that can be worn over any appearance. "" removes a slot.
class_name Outfit
extends Resource

@export var id := ""
@export var label := ""
@export var items: Dictionary = {}
@export var colors: Dictionary = {}

static func make(oid: String, lbl: String, its: Dictionary, cols := {}) -> Outfit:
	var o := Outfit.new()
	o.id = oid
	o.label = lbl
	o.items = its
	o.colors = cols
	return o
