class_name SeamGraph
extends RefCounted
## Which seam is related to which. A seam belongs to at most one relation at a time.

var links: Array[SeamLink] = []


func add(link: SeamLink) -> void:
	links.append(link)


func remove(link: SeamLink) -> void:
	links.erase(link)


func link_for(seam: SeamNode2D) -> SeamLink:
	for l in links:
		if l.involves(seam):
			return l
	return null


func count_owner(tag: String) -> int:
	var n := 0
	for l in links:
		if l.owner_tag == tag:
			n += 1
	return n


func oldest_of(tag: String) -> SeamLink:
	for l in links:
		if l.owner_tag == tag:
			return l
	return null


func clear() -> void:
	links.clear()
