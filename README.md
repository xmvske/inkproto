# Ink Immortal: procedural ink-wash prototype (Godot 4.5)

A look-test prototype for a 2D ink-wash cultivation game with real-time combat.
**No texture or sprite assets.** Every brush stroke, wash, character, effect and the paper are generated at runtime.

## Run
1. Install Godot 4.5.x (standard build, no .NET needed).
2. Open `project.godot` in the editor and press F5. You can also run `godot --path .` from this folder. The game starts on the world map.
3. Optional: run `godot --path . -- --autoplay` to let a simple bot fight, which is handy for watching the effects.

Controls: WASD/arrows to move, J or left mouse to attack with the equipped martial skill (hold to repeat; the mouse aims), K/Space to dash (i-frames),
I/U for the ultimate, 1 to equip Sword Art, 2 to equip Fist Art, R to restart,
**Tab switches between the cartoon (写意卡通, default) and traditional ink styles.** Start with `-- --trad` to begin in the traditional style.

## How the look is made
| Piece | File | Technique |
|---|---|---|
| Brush stroke | `scripts/ink/ink_batch.gd`, `shaders/ink_stroke.gdshader` | A path is Catmull-Rom smoothed into a triangle strip with a pressure curve (press, swell, taper). The shader gets arc length plus the across-brush coordinate, then adds ragged fibrous edges, bristle streaks and dry-brush "flying white" that increases toward the stroke end. |
| Ink wash | `shaders/ink_wash.gdshader` | Vertex-colour gradients (fan or strip) carry density. The shader adds pigment blooms and granulation. |
| Paper and screen | `shaders/post.gdshader` | Line "boil" (warp re-rolled 6x/s), ink bleed halo, rice-paper grain and fibres, stains and vignette. |
| Node base | `scripts/ink/ink_node.gd` | Each painted object owns a wash canvas item and a stroke canvas item. It repaints every frame if animated, or once if static. |
| World | `scripts/world/*` | Seeded parallax mountains (ridge strokes, texture strokes, moss dots), pines, faceted rocks, orchid grass, plum blossoms, sky with sun and birds, and persistent ground ink. |
| Characters | `scripts/actors/*` | Code-animated brush rigs: walk cycle, robe sway, fluttering sash and hair, sword swing arcs, a beast gait, telegraphs and hurt shake. |
| Effects | `scripts/game/fx.gd` | Crescent dry-brush slashes, sword-qi projectile, droplets that land as stains, impact rings, dash streak, ink burst and dissolve-on-death. |
| Game | `scripts/game/main.gd` | Waves, hit detection, hit-stop, screen shake, camera/parallax, autoplay bot. |

Palette: ink black, cinnabar red and paper only. Colours live in the shader uniforms.
Vertex colour channels are repurposed: r = ink density, g = dryness, b = hue (0 ink, 1 cinnabar), a = opacity.

Renderer: GL Compatibility, so it runs on low-end GPUs and is web/mobile-export friendly.

## Cartoon style preset (写意卡通)
- `InkNode.cartoon` is a global switch. Every painter has a `_paint_toon()` version: chibi cultivator, round ink-blob beasts, rounded mountains, 祥云 clouds, pad-canopy pines, blob rocks and plum blossoms.
- Palette (`shaders/palette.gdshaderinc`): ink, indigo 花青, celadon, ochre 赭石, white, skin, plum pink, cinnabar. `COLOR.b` picks the entry, and the `InkBatch.INK`/`INDIGO`/... constants name them.
- The stroke shader switches to crisp, slightly wobbly edges. The wash shader switches to 3-step cel bands. Both keep about 30% of the traditional texture (shader uniform `cartoon` = 0.7) so the result stays ink-like rather than flat vector art. Tune it in `InkNode.apply_style()`.
- Characters squash and stretch in the cartoon style. The effects become thick swooshes with a white core, hit stars, white hit-flash and "poof" clouds on death.
- Helpers: `InkBatch.fill`, `toon_blob`, `toon_stroke` (ink-outlined stroke), `tint_blob`/`tint_poly` (white base plus a translucent colour = 淡彩).

## Game systems (v2)
All numbers are in `scripts/game/data.gd`:
- **Realms:** Bronze Skin, Iron Bone, Meridian Opening, Will Condensation, Gang Qi, Innate. Each has HP, attack, speed and the cultivation needed to break through. Kills give cultivation. A breakthrough fully heals you and raises your stats.
- **Character stats:** HP, attack and speed come from the realm (`Player.apply_realm`).
- **Martial skill = basic attack.** Sword Art fires a fast flying sword that pierces everything in a line (damage = attack x1.0, 0.28 s interval). Fist Art throws close-range fist shadows that hit a small area hard (damage = attack x2.4, 0.5 s interval, the 3rd hit x1.3).
- **Ultimate:** one equipped slot. Ink Burst does attack x4 in a 200 px radius and costs 50 qi.
- **Enemies:** Minion A (7 HP / 3 atk, small and fast, one-eyed), Minion B (12 / 4, ink wolf), Minion C (35 / 2, slow stone beast), Elite A (80 / 7, red-striped horned elite with an aura). Contact damage equals the enemy's attack.
- **Waves** are defined in `GameData.FIELD_WAVES` and `GameData.WILD_WAVES` (v4).

## World, towns and the player screen (v3)
Game flow: **World map** → walk to a location and press **E**.
- **Town or village** (`scenes/town.tscn`): a walkable plaza. Stand at a door and press E to open the building. Walk to the red gate on the left to leave.
- **Wild zone** (`scenes/battle.tscn`): a fixed set of waves. Clearing them, retreating with Esc, or being defeated returns you to the map.

Press **C** anywhere to open the player screen, which pauses the game. It has four tabs:
- **Character:** portrait and stats.
- **Inventory:** 24 slots. Use pills and manuals.
- **Cultivation:** the realm ladder and cultivation bar. Breakthrough is now a manual **Break Through** button, plus a shortcut to take cultivation pills.
- **Skills:** equip learned martial skills.

Buildings (data in `GameData.BUILDINGS`):
- **Treasure Pavilion:** sells manuals and Foundation Pills, and buys beast cores and herbs.
- **Pill Tower:** sells Healing, Qi, Cultivation and Foundation pills.
- **Inn:** rest to restore HP for 5 stones.
- **Herb Shop** (villages): sells pills and herbs, and buys materials.

Persistent state lives in the autoload `GS` (`scripts/game/game_state.gd`): realm, cultivation, HP, spirit stones, inventory, known and equipped skills, and map position.
Locations, items, drops and buildings are all tables in `scripts/game/data.gd`.
Battle: Q uses a Qi pill, 1/2 swap between learned martial skills, Esc retreats. Kills drop spirit stones plus herbs or cores.
Screenshot tour: `godot --path . -- --shots=/some/dir` (this loads a demo save).

## 江州 · Simplified Chinese · bosses (v4)
- **Language and UI:** all in-game text is Simplified Chinese. One flat, modern theme (`UIKit.theme()`) is merged into the engine default theme at start-up, so every Control in every scene uses it. Fonts: Noto Sans SC for body text and Ma Shan Zheng for calligraphy titles. Both are OFL licensed, and the licence files are in `assets/fonts`.
- **Jiangzhou map (江州):** five cities, each with 2–3 villages, one 郊野 (countryside, minions only, 2 waves) and one 荒野 (wilderness, 3 waves, the last one has the boss). Each city ring has a tier from 0 to 4, matching realms 铜皮 to 罡气. The highest realm in Jiangzhou is 罡气 (`REGION_MAX_REALM`).
  - Tier 0: 青石城, 柳溪村, 杏花村, 青石郊野, 黑松林 (boss 墨角狰). This is the starter area.
  - Tier 1: 临江城, 落雁沼 (铁鬃狰). Tier 2: 白鹿城, 鹿鸣山 (裂地狰). Tier 3: 赤霞城, 赤霞岭 (赤焰狰). Tier 4: 云梦城, 云梦泽 (罡风狰王).
- **Tier scaling** on spawn: HP and attack ×`TIER_MULT` [1, 1.8, 3, 4.8, 7.6], cultivation ×[1, 3, 7, 16, 35], spirit stones ×(1 + 2·tier).
- **Materials:** 妖兽皮, 妖兽骨, 妖核, 精英妖核, 灵草, 狰角. Herb shops and the Treasure Pavilion buy them, and there is a 一键出售 (sell all) button.
- **Breakthrough pills:** when cultivation is full it stops at a bottleneck. Breaking through needs the matching 破境丹 (铁骨, 开脉, 凝意, 罡气). It is sold in the 丹塔 of a city of the right tier, and the boss drops it 100% of the time. 先天破境丹 cannot be obtained in Jiangzhou.
- **Boss** (`scripts/actors/boss.gd`, class `InkBoss`): super armour (it is not staggered).
  - Skills, which rotate: 冲撞 (red lane telegraph, then a charge), 墨雨 (red circles, then ink lands on them), 震地 (expanding shock rings; dash through them).
  - Below 50% HP it summons minions. Below 40% HP it enrages: faster, shorter cooldowns, red aura.
  - Presentation:
    - The intro has letterbox bars, a camera push-in, a roar, and a calligraphy title card (name plus 境界 · 荒野首领).
    - The screen darkens with a red vignette (`danger` uniform in `post.gdshader`).
    - A large bottom-centre health bar shows a delayed damage chunk, 50% and 40% markers and a 狂暴 tag.
    - On death: slow motion, an ink explosion and a 斩杀 card.

## Full screen, young cultivator, field boss, sound (v5–v6)
- **Full screen:** `window/size/mode=3` in `project.godot`. Press F11 to switch between full screen and a window.
- **Protagonist:** the cartoon rig in `player.gd` is now a young cultivator (少年修士) with taller proportions.
- **青石郊野 boss:** 灰鬃狰, a weaker starter boss (`boss_mult` 0.5: half HP, about 70% attack). It appears as an extra final wave (`FIELD_BOSS_WAVE`). The map label shows the boss name.
- **Sound effects:** `tools/sfx_gen.py` synthesises every effect from scratch using only numpy, and writes them to `assets/sfx/*.wav`.
  - Techniques: filtered-noise whooshes, metal/jade partials, Karplus-Strong plucks, war drums, an inharmonic gong, a formant-filtered roar and a small reverb.
  - `scripts/game/sfx.gd` plays them through a 16-voice pool with per-sound mix levels, pitch jitter and a hard limiter on the master bus. Call it from anywhere with `GS.sfx("name")`.
  - To change a sound, edit its recipe in the script and run `python tools/sfx_gen.py <name>`.

## Ink people, seclusion, martial tiers (v7)
- **Style split:** `InkNode.style_lock` sets each node's style: -1 follows Tab, 0 is always ink, 1 is always cartoon. People (`Player`, used for the hero and villagers) and combat effects (`InkFX`) are locked to the minimalist ink style. Beasts, bosses and the world still follow the global style (cartoon by default). The vector `AnimeRig` is kept in `scripts/actors/anime_rig.gd` but is no longer attached.
- **Seclusion (闭关):** cultivation is gained only by secluded training, counted in days.
  - Use the 修炼 page: 1, 7 or 30 days, or until full. It is unavailable during battle.
  - Days to fill each realm are set in `GS.SECLUSION_DAYS`: [8, 20, 45, 100, 240, …].
  - A day counter (第 N 日) shows in the HUD.
  - Kills no longer give cultivation (`GameData.KILLS_GIVE_CULTIVATION`). Pills still add it directly.
- **Martial tiers:** each martial skill has a `realm` field, the minimum realm that can use it. You can learn a higher-tier manual early, but you can't equip or use it until you reach that realm. Keys 1–4 switch between the usable skills you know.
  - 铜皮级: 流云剑法 (sword: heavy piercing flying sword, 0.9 s, ×2.2), 崩山拳 (fist).
  - 铁骨级: 惊鸿快剑 (swift: light swords every 0.3 s, ×0.65, ±10° spread, stops at the first hit), 断岳刀法 (blade: 120° fan, 120 px reach, 0.55 s, ×2.8).
  - Manuals are sold at 藏宝阁.

## v8 · 战斗资源与拳法流派

- 武学页只列出已习得的武学（未习得的秘籍去藏宝阁买）。按 1-5 切换。
- **血印**（断岳刀法）：命中有 30% 几率挂一层血印，第三刀连击时几率翻倍。每层使目标受到的所有伤害 +12%，最多 3 层，6 秒后消散。
- **势 / 释放**（疾风连拳，连拳流派）：每次命中积 1 层势，第三拳连击积 2 层，最多 20 层，3 秒不命中开始衰减。施展绝技时释放全部势：每层追加 0.5 倍攻击力的伤害，并扩大 6 像素范围。
- **护体**（崩山拳，重拳流派）：每次命中叠 1 层，最多 5 层。每层按比例减免 10% 受到的伤害；每挨一次打破一层，5 秒不命中开始消退。
- 显示：敌人头顶的朱砂墨滴是血印，主角头顶的墨点弧是势，脚下的青玉色墨环是护体，HUD 卡片底部有文字说明（`scripts/game/status_marks.gd`）。

## v9 · 战斗界面

- 底部武学技能栏（`scripts/ui/combat_bar.gd`）：
  - 已习得且境界可用的武学各占一格，按 1-5 或鼠标点击切换。当前武学是朱红底色，下方有小三角标记。
  - 攻击间隔以顺时针扇形遮罩显示冷却。
  - 闪避（K）和聚气丹（Q，显示持有数）各占一格。
  - 绝技（I）是圆形按钮，外环显示真气是否够用，够用时变金色。身上有势时，右上角会出现朱砂角标。
  - 悬停任意一格会弹出详情卡：名称、品阶、按键、描述和当前伤害。悬停绝技时还会显示这次释放的追加伤害。
- 技能栏左上方是状态印章：势、护体、血印。每个印章显示层数，外环显示消散前剩余的时间，叠满时会发金光，悬停可以看说明。
- 镜头拉高拉远（zoom 0.88）。首领血条移到屏幕顶部，按键提示移到右下角。
- 疾风连拳：攻击间隔 0.38 秒，伤害 ×1.0，距离 68，范围 56。每次朝前方扇形打出两道拳影（±0.34 弧度）。

## v10 · 鼠标指针、小境界与妖王

- **鼠标指针**（`scripts/ui/cursors.gd`，运行时用代码绘制，没有图片资源）：战斗中是朱砂准星，带白边和墨色描边，所以浅色纸面和深色妖兽上都看得清。鼠标移到技能栏上、打开菜单或在地图和城镇里时，换成带白边的墨笔箭头。
- **小境界**：每个大境界分为初期、中期、后期，分界点是修为条的三分之一和三分之二。
  - 修为跨过分界点时自动小突破，每升一阶加「当前境界与下一境界属性差」的 20%（`GS.STAGE_GAIN`）。
  - 大突破仍需要破境丹和「突破」按钮。
  - HUD 和人物页显示的是完整称号，例如「铜皮境中期」。修炼页的修为条上有分阶刻度，并会提示下一小境界加多少属性。
- **妖王**（`scripts/actors/demon_king.gd`，类名 `InkDemonKing`）：
  - 地图上新增地点类型 `lair`（妖王巢穴）。进去只有妖王一只，没有小妖波次，它也不会召唤小妖。
  - 首个妖王是黑风洞的「黑风妖王」（铜皮境，位于地图西南），气血约是首领的 2 倍，攻击更高。
  - 技能有冲撞、墨雨、震地，外加两个新技能：三连扑（三次短冲，每次重新瞄准）和墨环（两圈同心墨点，站在两圈之间的空隙才安全）。
  - 气血降到 50% 时狂暴，之后技能几乎连着放。
  - 击败后掉落：灵石 150 到 200、狰角、精魄、破境丹、凝神丹。

## v11 · 镜头、按键与身法

- **镜头**：拉远到 zoom 0.66，人物在屏幕上约为原来的 3/4。镜头横向跟随的范围会按缩放自动计算。
- **按键**：左键攻击，右键施展绝技（I/U 仍然可用），空格施展身法（K 仍然可用）。
- **身法武学**（`GameData.MOVEMENT`、`GS.movement`）：
  - 空格施展的是当前装备的身法，没装备时就是默认的「闪避」。
  - 身法秘籍学会后会自动装备（前提是当前没有装备身法）。武学页底部右侧可以在闪避和已学的身法之间切换。
  - 底部技能栏的身法格会显示对应的字和冷却。
- **惊雷拳影**（拳法身法，铜皮级，藏宝阁 180 灵石）：
  - 化作一道拳影，朝鼠标方向冲出 300 像素，用时 0.24 秒，冲撞途中无敌。
  - 路径上每只敌人受一次 1.8 倍攻击的伤害并被撞开。
  - 冷却 1.1 秒。

## v12 · 身法、客栈闭关与悬赏榜

- **没有默认身法**：没装备身法时，空格不起作用，技能栏的身法格显示灰色的「无」。身法秘籍在藏宝阁有售。
- **御剑掠影**（剑法身法，铜皮级，藏宝阁 200 灵石）：
  - 踏着一柄剑朝鼠标方向疾掠 380 像素，用时 0.28 秒，途中无敌。
  - 落地时朝前方扇形飞出三柄轻剑，每柄伤害为 0.9 倍攻击，命中第一只敌人即止。
  - 冷却 1.4 秒。
- **数值**：
  - 断岳刀法的范围从 120 加到 140。
  - 流云剑法的射程从 600 降到 520，伤害从 ×2.2 降到 ×1.9。
- **闭关只能在客栈**：
  - 客栈新增「闭关静室」，按天收房钱，价格由玩家境界决定：铜皮每天 2 灵石，往上依次是 4、7、12、20、32（`GS.ROOM_PRICE`）。只收实际住了的天数，灵石不够时会提前出关。
  - 修炼页现在只显示数值，并提示去客栈闭关。
- **悬赏榜**：城池和村落街尾各有一块告示牌，按 E 查看。
  - 每块榜同时张贴 3 张交材料的悬赏，赏银约为材料售价的 1.5 到 2 倍，地区等级越高赏得越多。
  - 每 7 日换一次榜（`GS.BOUNTY_PERIOD`）。

## v13 · 护盾与城中人物

- **护盾**（崩山拳，重拳流派）取代了原来按比例减伤的护体：
  - 每拳命中有 50% 几率获得护盾，第三拳必定获得。每次获得的点数等于攻击力（`shield_chance` / `shield_gain`）。
  - 护盾上限为气血的 60%。受伤时先扣护盾，1 点护盾抵 1 点伤害。
  - 5 秒内没有获得新护盾，就按每秒上限的 10% 消退。
  - 显示：脚下的青色环按护盾占上限的比例显示弧长；HUD 气血条后面显示「盾 N」；技能栏上方的状态印章上是「盾」字。
- **城中人物**（`scripts/ui/npc_panel.gd`，人物数据来自 `GS.town_npcs`）：
  - 每座城池或村落的人物是固定生成的：每栋建筑各有一位掌柜或丹师，另外有若干在街上走动的路人。每人有姓名、身份、境界（含初期/中期/后期）、外观和简介。
  - 屏幕顶部中间一行排开人物卡，显示头像、境界和姓名。放不下时只显示前几张，加一张「+N 展开全部」卡，点开是大弹窗。
  - 点击任意人物卡会弹出详情：大立绘、身份、境界、气血、攻击、所在地、简介，以及「印象」（对方比你强、与你同境或不如你）。按 Esc 或点击遮罩关闭。
