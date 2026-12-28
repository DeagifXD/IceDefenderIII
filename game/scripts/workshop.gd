extends RefCounted
const D=preload("res://scripts/data.gd")
const PRICES=[60,120]
const MAX_TIER=3
const FAST_PERIOD=.82
const SCAN_PERIOD=4.0
const BEAM=PI/4
const TRACK_TIME=1.75

# Individual mounting angles never change when another dish is placed or sold.
static func bearing(t:Dictionary,time:float) -> float:
	return fposmod(time*TAU/SCAN_PERIOD+t.radar_offset,TAU)

static func new_offset(towers:Array) -> float:
	var used=[]
	for other in towers:
		if other.type==11 and other.has("radar_offset"): used.append(other.radar_offset)
	for candidate in [0.0,TAU/3,TAU*2/3]:
		if candidate not in used: return candidate
	used.sort()
	var result=0.0
	var largest=0.0
	for i in used.size():
		var gap=(used[i+1] if i+1<used.size() else used[0]+TAU)-used[i]
		if gap>largest:
			largest=gap
			result=fposmod(used[i]+gap*.5,TAU)
	return result

static func core(tier:int) -> float:
	return 1.65+.15*(tier-1)

const BRANCH_NAMES={
	7:["坚壁","延展"],11:["霜脉","远照"],14:["增辉","广域"],
	18:["快修","大修"],19:["快充","重击"],20:["加速","扩域"],
	22:["寒潮","远猎"],24:["速蓄","震荡"],D.MINT:["快铸","精炼"]
}

static func catalog() -> Array:
	return D.ORDER.filter(func(k):return k not in D.TOOLS)

static func at(plans:Dictionary,k:int) -> Dictionary:
	return plans.get(k,{"tier":1,"branch":0})

static func can_edit(p:Dictionary,k:int) -> bool:
	return k in D.ORDER and k not in D.TOOLS and D.unlock_level(k)<=p.unlocked

static func price(rank:int) -> int:
	return PRICES[rank-1] if rank<MAX_TIER else 0

static func investment(rank:int) -> int:
	var paid=0
	for i in range(1,rank): paid+=price(i)
	return paid

static func improve(p:Dictionary,k:int) -> bool:
	if not can_edit(p,k): return false
	var tier=at(p.blueprints,k).tier
	if tier>=MAX_TIER or p.alloy<price(tier): return false
	p.alloy-=price(tier)
	p.blueprints[k]={"tier":tier+1,"branch":1 if tier+1==MAX_TIER else 0}
	return true

static func specialize(p:Dictionary,k:int,branch:int) -> bool:
	if not can_edit(p,k) or branch not in [1,2]: return false
	if at(p.blueprints,k).tier!=MAX_TIER: return false
	p.blueprints[k].branch=branch
	return true

static func refund(p:Dictionary,k:int) -> bool:
	if not can_edit(p,k) or not p.blueprints.has(k): return false
	p.alloy+=investment(p.blueprints[k].tier)
	p.blueprints.erase(k)
	return true

static func names(k:int) -> Array:
	return BRANCH_NAMES.get(k,["急速","重装"])

static func mint_output(tier:int,branch:int) -> String:
	return "每 %d 秒产出 %d 金币" % [mint_period(branch),income(tier,branch)]

static func description(k:int,plans:Dictionary) -> String:
	if k!=D.MINT: return D.USE[k]
	var plan=at(plans,k)
	return mint_output(plan.tier,plan.branch)

static func details(k:int) -> Array:
	match k:
		D.MINT: return [mint_output(MAX_TIER,1),mint_output(MAX_TIER,2)]
		7: return ["降低拦截损耗","力场两侧各延长 0.55 格"]
		11: return ["扫描命中附加短暂减速","扫描半径增加 0.55 格"]
		14: return ["增幅再提高 10 个百分点","增幅半径增加 0.55 格"]
		18: return ["维修间隔缩短 18%","维修量 +6，范围 +0.55 格"]
		19: return ["返航补给时间缩短 18%","冲撞 +10%，范围 +0.55 格"]
		20: return ["提高时域持续伤害","伤害 +10%，范围 +0.55 格"]
		22: return ["增强寒息并加快补给","伤害 +10%，范围 +0.55 格"]
		24: return ["蓄力时间缩短 18%","冲击波伤害提高 10%"]
	return ["工作间隔缩短 18%","伤害 +10%，范围 +0.55 格"]

# Shared by the workshop comparison and the battle simulation.
static func reach(k:int,tier:int,branch:int) -> float:
	if k in [D.MINT,24]: return D.RANGE[k]
	var growth=.38 if k==11 else .16
	return D.RANGE[k]+growth*(tier-1)+(.55 if branch==2 else 0.0)

static func damage_factor(tier:int,branch:int) -> float:
	return (1.0+.18*(tier-1))*(1.10 if branch==2 else 1.0)

static func moon_bonus(tier:int,branch:int) -> int:
	return 25+9*tier+10*int(branch==1)

static func wear(tier:int,branch:int,armored:bool) -> int:
	return ceili((62 if armored else 34)/(1+.35*(tier-1)+.6*int(branch==1)))

static func repair(tier:int,branch:int) -> int:
	return 9+4*(tier-1)+6*int(branch==2)

static func income(tier:int,branch:int) -> int:
	return 18 if branch==2 else [8,11,14][tier-1]

static func mint_period(branch:int) -> float:
	return 8.0 if branch==1 else D.CD[D.MINT]

static func stats(k:int,tier:int,branch:int) -> Array:
	var primary=["伤害倍率","%.2f 倍" % damage_factor(tier,branch)]
	var area=["作用半径","%.2f 格" % reach(k,tier,branch)]
	match k:
		D.MINT: return [["单次产出","%d 金币" % income(tier,branch)],["生产周期","%d 秒" % mint_period(branch)]]
		7: return [["普通机碰撞","消耗 %d" % wear(tier,branch,false)],["力场全宽","%.2f 格" % (2*reach(k,tier,branch))]]
		10: return [["首击伤害","%.1f" % (D.DAMAGE[k]*damage_factor(tier,branch))],["满咒伤害","%.1f" % (2*D.DAMAGE[k]*damage_factor(tier,branch))]]
		11: return [["常显半径","%.2f 格" % core(tier)],["扫描半径",area[1]]]
		14: primary=["月光增伤","+%d%%" % moon_bonus(tier,branch)]
		18: primary=["单次维修","%d 耐久" % repair(tier,branch)]
		24: area=["蓄力时间","%.2f 秒" % (D.CD[k]*(FAST_PERIOD if branch==1 else 1.0))]
	return [primary,area]
