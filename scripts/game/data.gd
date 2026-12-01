## 游戏数据表 (Game data tables). (spec) = from the design brief; others are placeholders to tune.
class_name GameData
extends RefCounted

## 境界 Realms. exp = 突破到下一境界所需修为. pill = 突破所需丹药.
const REALMS := [
	{"id": "bronze_skin", "name": "铜皮", "hp": 50.0, "atk": 5.0, "speed": 240.0, "exp": 40, "pill": "pill_break_1"},   # hp/atk (spec)
	{"id": "iron_bone", "name": "铁骨", "hp": 90.0, "atk": 9.0, "speed": 250.0, "exp": 120, "pill": "pill_break_2"},
	{"id": "meridian_opening", "name": "开脉", "hp": 150.0, "atk": 14.0, "speed": 260.0, "exp": 300, "pill": "pill_break_3"},
	{"id": "will_condensation", "name": "凝意", "hp": 240.0, "atk": 21.0, "speed": 270.0, "exp": 700, "pill": "pill_break_4"},
	{"id": "gang_qi", "name": "罡气", "hp": 380.0, "atk": 32.0, "speed": 280.0, "exp": 1500, "pill": "pill_break_5"},
	{"id": "innate", "name": "先天", "hp": 600.0, "atk": 48.0, "speed": 290.0, "exp": -1, "pill": ""},
]
## 江州最高境界: 罡气 (index 4). 先天破境丹 is not obtainable in Jiangzhou.
const REGION_MAX_REALM := 4

## Enemy stats are multiplied by the zone tier (tier = the realm the zone is meant for).
## Cultivation comes from seclusion (闭关, see GS.seclude). Set true to also gain it from kills.
const KILLS_GIVE_CULTIVATION := false

const TIER_MULT := [1.0, 1.8, 3.0, 4.8, 7.6]

## 妖兽 Enemies (tier-0 values). hp/atk of A/B/C/Elite A are (spec).
const ENEMIES := {
	"minion_a": {"name": "墨灵", "hp": 7.0, "atk": 3.0, "speed": 150.0, "size": 0.75, "exp": 2, "look": "imp"},
	"minion_b": {"name": "墨狼", "hp": 12.0, "atk": 4.0, "speed": 120.0, "size": 1.0, "exp": 3, "look": "wolf"},
	"minion_c": {"name": "石甲兽", "hp": 35.0, "atk": 2.0, "speed": 75.0, "size": 1.4, "exp": 5, "look": "stone"},
	"elite_a": {"name": "赤纹墨虎", "hp": 80.0, "atk": 7.0, "speed": 115.0, "size": 1.75, "exp": 20, "look": "elite"},
	"boss": {"name": "狰", "hp": 420.0, "atk": 9.0, "speed": 105.0, "size": 2.9, "exp": 60, "look": "boss"},
	# 妖王: a lone lord far above a 首领 (≈2× hp, harder hits, more skills, no minions)
	"demon_king": {"name": "妖王", "hp": 900.0, "atk": 12.0, "speed": 118.0, "size": 3.5, "exp": 150, "look": "elite"},
}

## 武学 Martial skills decide the basic attack. dmg = multiplier on attack, interval = seconds per attack.
## realm = 武学品阶: the lowest realm (index into REALMS) that can wield it. Lower realms can learn the
## manual but cannot equip or use the skill.
const MARTIAL := {
	"sword_art": {"name": "流云剑法", "kind": "剑法", "type": "sword", "realm": 0, "dmg": 1.9, "interval": 0.9,
		"proj_speed": 900.0, "range": 520.0, "pierce": true, "size": 1.35,
		"desc": "远程，攻速慢（0.9 秒）。御使一柄重剑飞出，贯穿直线上的所有敌人。"},
	"fist_art": {"name": "崩山拳", "kind": "重拳", "type": "fist", "faction": "heavy", "realm": 0, "dmg": 2.4, "interval": 0.5, "reach": 58.0, "radius": 62.0,
		"shield_chance": 0.5, "shield_gain": 1.0,
		"desc": "近身，攻速中等，小范围高伤害。命中有 50% 几率（第三拳必定）获得【护盾】，数值等于攻击力，至多气血的 60%。受伤先扣护盾。"},
	"chain_fist": {"name": "疾风连拳", "kind": "连拳", "type": "fist", "faction": "chain", "realm": 0, "dmg": 1.0, "interval": 0.38, "reach": 68.0, "radius": 56.0, "shadows": 2, "fan": 0.34,
		"desc": "近身，攻速快，一次向前方扇形打出两道拳影。命中积蓄【势】（至多 20 层），施展绝技时【释放】全部势，追加伤害。"},
	"swift_sword": {"name": "惊鸿快剑", "kind": "剑法", "type": "swift", "realm": 1, "dmg": 0.65, "interval": 0.3,
		"proj_speed": 1250.0, "range": 480.0, "pierce": false, "size": 0.75, "spread": 0.17,
		"desc": "远程，攻速极快（0.3 秒）。轻剑连发，飞出时略有散射，单发伤害较低，命中即止。"},
	"blade_art": {"name": "断岳刀法", "kind": "刀法", "type": "blade", "realm": 1, "dmg": 2.8, "interval": 0.55,
		"reach": 140.0, "arc": 2.1,
		"mark_chance": 0.3,
		"desc": "中距离，攻速中等，扇形横斩。命中有几率留下【血印】，每层使目标受到的伤害 +12%（至多 3 层）。"},
}

## 身法 Movement arts: replace the default 闪避 on Space. cd = cooldown (s), dist/time = the dash,
## dmg = attack multiplier dealt to every enemy on the path (once each), width = hit half-width.
## There is no default movement: until a 身法 is learned and equipped, Space does nothing.
const NO_MOVEMENT := {"name": "未装备", "kind": "身法", "cd": 0.0, "glyph": "无",
	"desc": "尚未装备身法。身法秘籍可在藏宝阁购得，习得后在武学页装备，战斗中按空格施展。"}
const MOVEMENT := {
	"sword_ride": {"name": "御剑掠影", "kind": "剑法身法", "type": "sword", "realm": 0, "cd": 1.4, "dist": 380.0, "time": 0.28,
		"dmg": 0.9, "swords": 3, "spread": 0.26, "glyph": "御",
		"desc": "踏剑而行，朝鼠标方向疾掠一大段距离，途中刀枪不入；落地时剑气三分，向前方扇形飞出三柄轻剑。"},
	"fist_dash": {"name": "惊雷拳影", "kind": "拳法身法", "type": "fist", "realm": 0, "cd": 1.1, "dist": 300.0, "time": 0.24,
		"dmg": 1.8, "width": 46.0, "glyph": "冲",
		"desc": "化作一道拳影，朝鼠标方向冲撞一段距离，路径上的敌人皆受重击并被撞开。冲撞途中刀枪不入。"},
}

## 绝技 Ultimate skills (one equipped). cost = qi.
const ULTIMATES := {
	"ink_burst": {"name": "泼墨乾坤", "dmg": 4.0, "radius": 200.0, "cost": 50.0, "desc": "以身为笔，泼墨四溅，震伤并击退周围所有敌人。若身负【势】，一并释放。"},
}

## 物品 Items. price = 买入价 (卖出为一半). tier = 出售该物品的最低城池等级.
const ITEMS := {
	"healing_pill": {"name": "回春丹", "kind": "丹药", "price": 8, "icon": "pill_red", "desc": "恢复 40% 气血。"},
	"qi_pill": {"name": "聚气丹", "kind": "丹药", "price": 10, "icon": "pill_indigo", "desc": "战斗中按 Q 服用，恢复 60 点真气。"},
	"cultivation_pill": {"name": "培元丹", "kind": "丹药", "price": 25, "icon": "pill_gold", "desc": "增加 15 点修为。"},
	"focus_pill": {"name": "凝神丹", "kind": "丹药", "price": 60, "icon": "pill_white", "desc": "静心凝神，增加 50 点修为。"},
	"pill_break_1": {"name": "铁骨破境丹", "kind": "破境丹", "price": 60, "icon": "pill_break", "tier": 0, "desc": "突破至【铁骨境】所需丹药。"},
	"pill_break_2": {"name": "开脉破境丹", "kind": "破境丹", "price": 180, "icon": "pill_break", "tier": 1, "desc": "突破至【开脉境】所需丹药。"},
	"pill_break_3": {"name": "凝意破境丹", "kind": "破境丹", "price": 450, "icon": "pill_break", "tier": 2, "desc": "突破至【凝意境】所需丹药。"},
	"pill_break_4": {"name": "罡气破境丹", "kind": "破境丹", "price": 1100, "icon": "pill_break", "tier": 3, "desc": "突破至【罡气境】所需丹药。江州所能求得的最高丹药。"},
	"pill_break_5": {"name": "先天破境丹", "kind": "破境丹", "price": 99999, "icon": "pill_break", "tier": 9, "desc": "突破至【先天境】所需丹药。江州境内无处可求。"},
	"beast_hide": {"name": "妖兽皮", "kind": "材料", "price": 4, "icon": "hide", "desc": "低阶妖兽的皮毛，可在药铺或藏宝阁出售。"},
	"beast_bone": {"name": "妖兽骨", "kind": "材料", "price": 6, "icon": "bone", "desc": "坚硬的兽骨，炼器师常收。"},
	"beast_core": {"name": "妖核", "kind": "材料", "price": 12, "icon": "core", "desc": "妖兽体内凝结的墨核。"},
	"elite_core": {"name": "精英妖核", "kind": "材料", "price": 45, "icon": "core_red", "desc": "精英妖兽的妖核，灵气浓郁。"},
	"zheng_horn": {"name": "狰角", "kind": "材料", "price": 160, "icon": "horn", "desc": "首领「狰」的独角，藏宝阁高价收购。"},
	"spirit_herb": {"name": "灵草", "kind": "材料", "price": 4, "icon": "herb", "desc": "常见灵草，炼丹师的原料。"},
	"manual_fist_art": {"name": "《崩山拳》", "kind": "秘籍", "price": 80, "icon": "book", "skill": "fist_art", "desc": "铜皮级重拳【崩山拳】：拳重势沉，命中几率获得护盾。"},
	"manual_fist_dash": {"name": "《惊雷拳影》", "kind": "秘籍", "price": 180, "icon": "book", "movement": "fist_dash", "desc": "铜皮级拳法身法【惊雷拳影】：化作拳影朝鼠标方向冲撞，路径伤敌。"},
	"manual_sword_ride": {"name": "《御剑掠影》", "kind": "秘籍", "price": 200, "icon": "book", "movement": "sword_ride", "desc": "铜皮级剑法身法【御剑掠影】：踏剑疾掠，落地时三剑齐发。"},
	"manual_chain_fist": {"name": "《疾风连拳》", "kind": "秘籍", "price": 140, "icon": "book", "skill": "chain_fist", "desc": "铜皮级连拳【疾风连拳】：快拳积势，绝技时一并释放。"},
	"manual_sword_art": {"name": "《流云剑法》", "kind": "秘籍", "price": 80, "icon": "book", "skill": "sword_art", "desc": "铜皮级剑法【流云剑法】：御剑贯穿一线。"},
	"manual_swift_sword": {"name": "《惊鸿快剑》", "kind": "秘籍", "price": 220, "icon": "book", "skill": "swift_sword", "desc": "铁骨级剑法【惊鸿快剑】：轻剑连发，略带散射。铁骨境方可施展。"},
	"manual_blade_art": {"name": "《断岳刀法》", "kind": "秘籍", "price": 240, "icon": "book", "skill": "blade_art", "desc": "铁骨级刀法【断岳刀法】：扇形横斩，几率留下血印。铁骨境方可施展。"},
}

## 掉落 Drops: stones range (× (1 + tier)), then [item, chance] pairs.
const DROPS := {
	"minion_a": {"stones": [1, 2], "items": [["spirit_herb", 0.3], ["beast_hide", 0.2]]},
	"minion_b": {"stones": [1, 3], "items": [["beast_hide", 0.45], ["beast_bone", 0.15]]},
	"minion_c": {"stones": [2, 4], "items": [["beast_bone", 0.5], ["beast_core", 0.25]]},
	"elite_a": {"stones": [8, 14], "items": [["elite_core", 1.0], ["beast_core", 0.5]]},
	"boss": {"stones": [40, 60], "items": [["zheng_horn", 1.0], ["elite_core", 1.0], ["__break_pill", 1.0]]},
	"demon_king": {"stones": [150, 200], "items": [["zheng_horn", 1.0], ["elite_core", 1.0], ["__break_pill", 1.0], ["focus_pill", 1.0], ["focus_pill", 0.5]]},
}

## 建筑 Buildings.
const BUILDINGS := {
	"treasure_pavilion": {"name": "藏宝阁", "sells": ["manual_fist_art", "manual_chain_fist", "manual_fist_dash", "manual_sword_ride", "manual_sword_art", "manual_swift_sword", "manual_blade_art", "focus_pill"], "buys": true,
		"desc": "收罗天下奇珍秘籍，亦高价收购妖兽材料。"},
	"pill_tower": {"name": "丹塔", "sells": ["healing_pill", "qi_pill", "cultivation_pill", "__break_pills"], "buys": false,
		"desc": "炼丹师坐镇，出售各品丹药与破境丹。城池越大，丹药越高阶。"},
	"inn": {"name": "客栈", "sells": [], "buys": false, "rest": 5, "desc": "住店歇息一晚，气血尽复。"},
	"herb_shop": {"name": "药铺", "sells": ["healing_pill", "qi_pill"], "buys": true, "desc": "乡间药铺，收购兽皮灵草，价钱公道。"},
}

## 江州 locations. tier = which realm the area is meant for (0 = 铜皮 beginner).
## type: city / village / field (郊野, beginner-style, minions only) / wild (荒野, elites + boss).
const CITY_BUILDINGS := ["treasure_pavilion", "pill_tower", "inn"]
const VILLAGE_BUILDINGS := ["herb_shop", "inn"]

const LOCATIONS := [
	# --- 青石城 (tier 0, start) ---
	{"id": "qingshi", "name": "青石城", "type": "city", "tier": 0, "pos": Vector2(900, 2080)},
	{"id": "liuxi", "name": "柳溪村", "type": "village", "tier": 0, "pos": Vector2(560, 1880)},
	{"id": "xinghua", "name": "杏花村", "type": "village", "tier": 0, "pos": Vector2(1220, 2330)},
	{"id": "qingshi_field", "name": "青石郊野", "type": "field", "tier": 0, "pos": Vector2(620, 2400), "boss": "灰鬃狰", "boss_mult": 0.5},
	{"id": "black_pine", "name": "黑松林", "type": "wild", "tier": 0, "pos": Vector2(330, 1560), "boss": "墨角狰"},
	# 妖王巢穴 (lair): one demon king alone, no waves
	{"id": "heifeng_cave", "name": "黑风洞", "type": "lair", "tier": 0, "pos": Vector2(230, 2250), "boss": "黑风妖王"},
	# --- 临江城 (tier 1) ---
	{"id": "linjiang", "name": "临江城", "type": "city", "tier": 1, "pos": Vector2(1900, 1800)},
	{"id": "yuge", "name": "渔歌村", "type": "village", "tier": 1, "pos": Vector2(1650, 2150)},
	{"id": "daoxiang", "name": "稻香村", "type": "village", "tier": 1, "pos": Vector2(2240, 2050)},
	{"id": "shiqiao", "name": "石桥村", "type": "village", "tier": 1, "pos": Vector2(1780, 1520)},
	{"id": "linjiang_field", "name": "临江郊野", "type": "field", "tier": 1, "pos": Vector2(2020, 2420)},
	{"id": "luoyan", "name": "落雁沼", "type": "wild", "tier": 1, "pos": Vector2(1480, 2560), "boss": "铁鬃狰"},
	# --- 白鹿城 (tier 2) ---
	{"id": "bailu", "name": "白鹿城", "type": "city", "tier": 2, "pos": Vector2(3150, 2000)},
	{"id": "taoyuan", "name": "桃源村", "type": "village", "tier": 2, "pos": Vector2(2860, 2300)},
	{"id": "zhulin", "name": "竹林村", "type": "village", "tier": 2, "pos": Vector2(3480, 2250)},
	{"id": "bailu_field", "name": "白鹿郊野", "type": "field", "tier": 2, "pos": Vector2(3500, 1760)},
	{"id": "luming", "name": "鹿鸣山", "type": "wild", "tier": 2, "pos": Vector2(3700, 2520), "boss": "裂地狰"},
	# --- 赤霞城 (tier 3) ---
	{"id": "chixia", "name": "赤霞城", "type": "city", "tier": 3, "pos": Vector2(2950, 900)},
	{"id": "fengye", "name": "枫叶村", "type": "village", "tier": 3, "pos": Vector2(2620, 1180)},
	{"id": "songfeng", "name": "松风村", "type": "village", "tier": 3, "pos": Vector2(3300, 1180)},
	{"id": "chixia_field", "name": "赤霞郊野", "type": "field", "tier": 3, "pos": Vector2(2560, 760)},
	{"id": "chixia_ridge", "name": "赤霞岭", "type": "wild", "tier": 3, "pos": Vector2(3620, 560), "boss": "赤焰狰"},
	# --- 云梦城 (tier 4, highest) ---
	{"id": "yunmeng", "name": "云梦城", "type": "city", "tier": 4, "pos": Vector2(1450, 760)},
	{"id": "luoxia", "name": "落霞村", "type": "village", "tier": 4, "pos": Vector2(1120, 1020)},
	{"id": "qingquan", "name": "清泉村", "type": "village", "tier": 4, "pos": Vector2(1800, 1000)},
	{"id": "yunmeng_field", "name": "云梦郊野", "type": "field", "tier": 4, "pos": Vector2(1900, 560)},
	{"id": "yunmeng_marsh", "name": "云梦泽", "type": "wild", "tier": 4, "pos": Vector2(700, 520), "boss": "罡风狰王"},
]

## Wave templates per area type (enemy ids); tier scaling is applied on spawn.
const FIELD_WAVES := [
	["minion_a", "minion_a", "minion_a", "minion_b"],
	["minion_a", "minion_b", "minion_b", "minion_c", "minion_a"],
]
## Extra final wave for a 郊野 that has a boss (e.g. 青石郊野's 灰鬃狰, a weaker starter boss).
const FIELD_BOSS_WAVE := ["boss", "minion_a", "minion_a"]
## 妖王巢穴: the demon king alone.
const LAIR_WAVES := [["demon_king"]]
const WILD_WAVES := [
	["minion_b", "minion_b", "minion_c", "minion_a", "minion_a"],
	["minion_c", "minion_b", "minion_b", "elite_a", "minion_a"],
	["boss", "minion_a", "minion_a"],
]
