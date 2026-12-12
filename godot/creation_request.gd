extends RefCounted
## What the character screen should do the next time it opens: {} is a new game (all six
## characters on show), otherwise {"id": origin, "mode": "create" or "respec"} for one character.
static var _next:Dictionary={}

static func ask(id:String,mode:String)->void:
	_next={"id":id,"mode":mode}

static func take()->Dictionary:
	var request:=_next
	_next={}
	return request
