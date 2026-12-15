extends SceneTree

const House = preload("res://house.gd")
const Battle = preload("res://battle.gd")

func _init() -> void:
	var h := House.new()
	var u := h.roster[0]
	assert(not h.trade("Wind bell",false))
	assert(not h.trade("Crane cord",true))
	assert(h.funds == 100)
	var b := Battle.new(h,h.roster.slice(0,2),0,0)
	b.finish("Victory")
	b.finish("Victory")
	assert(h.funds == 130 and b.coins == 30)
	for item: String in House.Member.Goods.ITEMS:
		var details: Array = House.Member.Goods.ITEMS[item]
		var method: String = {"HP":"max_hp","ATK":"attack","DEF":"defense","Speed":"speed","Evasion":"evasion","Accuracy":"accuracy"}[details[1]]
		var base: int = u.call(method)
		h.funds = 500
		h.ranks.Craftsmanship = 1
		if item in House.Member.Goods.RANK:
			assert(not h.trade(item,false))
			h.ranks.Craftsmanship = House.Member.Goods.RANK[item]
		h.ranks.Commerce = 1
		var cost := h.price(item,false)
		h.ranks.Commerce = 99
		assert(h.price(item,false) < cost and h.price(item,true) < h.price(item,false))
		assert(h.trade(item,false) and h.equip_accessory(u,item))
		assert(u.call(method) == base + details[2])
		assert(not h.trade(item,true) and not h.equip_accessory(h.roster[1],item))
		assert(h.equip_accessory(u,"") and u.call(method) == base)
		assert(h.trade(item,true) and h.spare(item) == 0 and h.funds < 500)
	print("Shop checks passed")
	quit()
