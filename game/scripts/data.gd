extends RefCounted

const CHAPTERS = ["初雪边境","冰封峡谷","永夜森林","熔火要塞","冰城之心"]
const ROMAN = ["I","II","III","IV","V"]
const INTRO = ["晨光掠过松林，帝国的先遣队已越过山脊。","寒流封住了河谷，舰队沿冰瀑上空突入。","极光照亮树冠，机群的轮廓在雾中消失。","熔炉正在运转，切断帝国的空中补给。","城内灯火未灭，这是最后的防线。"]
const T = ["炮塔","糖拐杖塔","步枪塔","冰封塔","大炮塔","弓箭塔","火焰塔","护盾塔","雷电塔","灵宝塔","奥法塔","侦测塔","毒雾塔","引力塔","月光塔","导弹塔","激光塔","电磁塔","维修塔","无人机塔","时空塔","棱镜塔","冰龙塔","天罚塔","冰晶核心塔","铸金塔",
	"震爆弹","浮台","能量罩","猎金塔","弹簧塔","雪崩塔","警戒塔","绞索塔","避雷塔","封舱塔","回声塔","猎雾塔","汲能塔","霜裂塔","潮汐塔","驱散塔","磁轨塔","熔芯塔","截击塔","脉冲塔","反应塔","折跃塔","极光塔","风眼塔","破晓塔"]
const USE = [
	"单发速瞄，稳定拦截散兵","黏糖弹跳两次，拖慢机群","三发点射，短暂停火换弹","环形冰脉，冻结近身机群","预判落点，榴弹范围轰炸",
	"贯穿一条直线，适合纵列","持续喷火，扇区叠加灼烧","横向力场，撞毁敌机损耗耐久","跳电四次，破甲目标导电增伤","收集附近残骸，释能并回能",
	"穿甲叠咒，满咒斩杀残血机","近距常显，远距旋扫追踪","留下腐蚀云，抑制敌机再生","引力井聚拢敌机，封锁跃迁","月光增幅附近友塔的伤害",
	"双弹分头追击，末端爆破","持续锁定增温，三倍破盾","电磁过载，破甲并推迟投弹","维修附近设施及力场耐久","无人机离巢冲撞，返航补给",
	"时域减速，逆转敌机跃迁","借友塔折射，瓦解镜像编队","冰龙巡猎，持续扇形寒息","标记落点，延时贯天轰击","蓄力后扩散全场冲击波","定期铸造金币，瘫痪时停产",
	"点地引爆，消灭半径 2.2 格内普通机，首领受 280 伤害","填补一格裂谷，再在上面建塔，整场有效","给己方塔附加 80 护盾，抵挡瘫痪，不叠加","追击高赏金目标，击落追加赏金","将最前方敌机弹回，首领仅短退","敌机聚集时引爆雪崩，单机慢蓄力","专打高速冲锋机，航速越快伤害越高","锁链牵住两机，双方分摊额外伤害","为附近塔净化瘫痪，同时电击敌机","封闭投放舱，阻止分裂和增援","复制刚才的打击，延时再击同一目标","追踪目标增伤，优先猎杀隐形机","汲取敌机护盾，转化为指挥能量","粉碎冰冻目标，在周围引发碎冰爆炸","沿裂谷放电，同时打击所有水面敌机","驱散范围内加速与再生，造成净化伤害","单次打穿厚甲，瞄准高耐久目标","牺牲自身部分耐久，引发熔火爆发","打断即将投弹或俯冲的敌机","清空护盾，依护盾强度引发爆炸","附近友塔损伤越重，反击威力越高","布置时空印记，将目标送回标记点","越过前排，优先扫射远端整排敌机","环形风暴，外圈高伤，内圈减速","按已击落数蓄能，优先重创首领"]
const COUNTER=[0,1,2,3,4,31,6,7,8,9,10,11,12,13,11,15,16,17,18,19,20,21,22,23,24,
	29,2,3,31,32,3,2,29,5,8,11,34,11,38,11,38,12,28,17,15,20,21,22,35,44,28]
const RAIDER=50
# One additional threat can accompany a level's featured aircraft.
const RAIDS={14:[3],17:[2,4],21:[3],24:[2,4],27:[4],30:[2,4],33:[3,5],35:[2,4],37:[2,4],39:[3],41:[2,4],44:[1,3,5],46:[2,4],48:[2,4],49:[2,4]}
const BOMB=26
const RAFT=27
const COVER=28
const TOOLS=[BOMB,RAFT,COVER]
const DECK_SIZE=12
const PER_CHAPTER=10
const LAST=49
const BOSS=[4,9,14,19,24]
const ENCOUNTER=[
	0,1,25,2,26,3,27,28,29,4,
	5,30,31,6,32,7,33,8,34,9,
	10,11,35,12,36,13,37,38,39,14,
	15,40,16,41,17,42,18,43,44,19,
	20,45,21,46,22,47,23,48,49,24
]
const HOTKEYS=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL]
const HOTLABELS=["1","2","3","4","5","6","7","8","9","0","-","="]

static func aircraft_level(k:int) -> int:
	return 14 if k==RAIDER else ENCOUNTER.find(k)

static func raid_wave(n:int,w:int,endless:bool) -> bool:
	# Waves are zero-based. Endless air raids start on wave two.
	return w%3==1 if endless else w in RAIDS.get(n,[])

static func raid_entry(n:int,w:int,endless:bool) -> float:
	var turn=int(w/3.0) if endless else n+int(w/2.0)
	return -1.0 if turn%2==0 else 1.0

static func rank_at(n:int) -> float:
	return chapter(n)*5.0+4.0*(n%PER_CHAPTER)/9.0

static func detector_needed(n:int,endless:=false) -> bool:
	# After six waves the endless pool includes every previous non-boss aircraft.
	if endless: return n>=aircraft_level(11)
	return foggy(n) or wave_pool(n).any(func(k): return k in [11,35,37,39])

static func wave_pool(n:int) -> Array:
	var candidates=ENCOUNTER.slice(maxi(0,n-8),n+1).filter(func(k):return k not in BOSS)
	# Later sorties deliberately mix formation support with an earlier threat.
	var reinforcements={8:[1,3],14:[25,30],19:[30,6],23:[29],25:[5],29:[35,37],33:[12],36:[31],39:[6,30],43:[11],44:[40],46:[35],47:[6,23],48:[30,35],49:[35,40,37]}
	candidates.append_array(reinforcements.get(n,[]))
	return candidates

const WIN_ALLOY=30
const CLEAR_ALLOY=60
const STAR_ALLOY=20
const WAVE_ALLOY=5

static func alloy_reward(outcome:int,previous:int,cleared:int,endless:bool) -> int:
	if endless or outcome<=0: return WAVE_ALLOY*cleared
	return WIN_ALLOY+(CLEAR_ALLOY if previous==0 else 0)+maxi(0,outcome-previous)*STAR_ALLOY

static func migrate(profile:Dictionary) -> Dictionary:
	if profile.get("version",1)<2: expand_campaign(profile)
	if profile.get("version",1)<3:
		profile.alloy=0
		profile.blueprints={}
		for stars in profile.get("stars",[]):
			if stars>0: profile.alloy+=alloy_reward(stars,0,6,false)
		profile.version=3
	return profile

static func expand_campaign(profile:Dictionary):
	var stars=[]
	stars.resize(50)
	stars.fill(0)
	for n in mini(25,profile.get("stars",[]).size()): stars[ENCOUNTER.find(n)]=profile.stars[n]
	profile.stars=stars
	profile.seen=profile.get("seen",[]).map(func(n):return ENCOUNTER.find(n))
	profile.unlocked=ENCOUNTER.find(profile.get("unlocked",0))
	var checkpoint=profile.get("battle",{})
	if not checkpoint.is_empty():
		var old=checkpoint.n
		checkpoint.n=ENCOUNTER.find(old)
		for k in TOOLS:
			if (k==BOMB and old>=3) or (k==RAFT and ravine(checkpoint.n)) or (k==COVER and old>=7):
				if k not in checkpoint.army: checkpoint.army.append(k)
	profile.version=2

static func foggy(n:int,endless:=false) -> bool:
	return not endless and n in [21,22,23,25,26,27,28,29,37,42,46,48,49]

static func ravine(n:int,endless:=false) -> bool:
	return endless or n in [10,11,12,13,14,15,16,17,18,19,25,27,34,40,46,47]

static func thermal(n:int) -> bool:
	return n in [30,31,32,33,34,35,36,37,38,39,44,46]

# Launch cells replace an equal number of rocks, never water, vents or rear spawn lines.
const FORESTS={6:1,8:2,12:2,16:2,20:2,22:2,23:3,25:2,26:3,28:3,29:3,32:2,36:3,38:3,40:3,42:3,45:3,47:3}
const SCRAMBLE=4.0

static func thickets(n:int,endless:=false) -> Array:
	var result=[]
	var count=FORESTS.get(n,0)
	if count==0: return result
	var dim=size_at(n)
	var avoid=gaps(n,endless)+vents(n,endless)
	for j in count:
		var col=floori((j+.5)*dim.x/count)
		var row=roundi(dim.y*(.32+.14*((n+j*2)%3)))
		var center=Vector2i(col,row)
		for dy in [0,-1,1,-2,2,-3]:
			var cell=center+Vector2i(0,dy)
			if cell.y>=2 and cell.y<=dim.y-4 and cell not in avoid:
				result.append(cell)
				break
	return result

static func terrain(n:int) -> String:
	var tags=[]
	if ravine(n): tags.append("冰裂谷")
	if foggy(n): tags.append("极夜雾")
	if thermal(n): tags.append("地热口")
	if n in FORESTS: tags.append("林巢")
	return " · ".join(tags)

static func advice(n:int,endless:=false) -> String:
	if endless: return "裂谷先铺浮台    /    错排建塔，分散轰炸伤害"
	var hints=[]
	if n in FORESTS: hints.append("震爆弹摧毁林巢")
	if ravine(n): hints.append("裂谷先铺浮台")
	if foggy(n): hints.append("雷达近距常显，远距旋扫")
	elif detector_needed(n): hints.append("侦测塔揭露隐形编队")
	if thermal(n): hints.append("橙格攻速 +50%，每 10 秒扣 12 耐久")
	if n==4: hints.append("震爆弹可解围")
	if n==14: hints.append("能量罩防横向轰炸")
	if n==40: hints.append("时空塔可逆转跃迁")
	if n==42: hints.append("棱镜折射可击碎幻象")
	return "    /    ".join(hints)

static func gaps(n:int,endless:=false) -> Array:
	var cells=[]
	if ravine(n,endless):
		var seed_id=ENCOUNTER[n]
		var size=size_at(n)
		for i in size.x:
			var y=floori(size.y*.45)+roundi(sin(i*.58+seed_id))
			cells.append(Vector2i(i,y))
			if seed_id>5 and (i+seed_id)%5<2: cells.append(Vector2i(i,y+1))
	return cells

static func vents(n:int,endless:=false) -> Array:
	var cells=[]
	if thermal(n):
		var size=size_at(n)
		for j in 6:
			cells.append(Vector2i(2+j*3,2+(j*3+ENCOUNTER[n])%(size.y-4)))
	var water=gaps(n,endless)
	return cells.filter(func(cell): return cell not in water)

const E = ["侦察机","蜂群无人机","高速战机","冲锋机","钢铁秃鹫","编队战机","重甲运输机","自爆机","分裂机","裂谷巨鲸","幻影战机","隐形机","再生战机","闪避战机","幽影幻翼","远程轰炸机","护盾机","超重装甲机","攻城机","战争熔炉","瞬移战机","镜像机","空中堡垒","巨型运兵舰","帝国空中母舰",
	"运金轻艇","滑翔翼","弹跳机","结阵机","急救艇","索敌蜂","断电机","盗金鸦","诱饵艇","磁爆机","幽潜机","覆霜机","化雾机","摄能机","夜航机","盾卫艇","熔岩机","追猎者","灭火机","反应炉艇","回溯机","净空机","破壁机","中继舰","曙光猎手","横掠轰炸机"]
const THREAT = ["低空试探，编队逼近","成群来袭，耐久低","高速切入侧翼","接近城墙时加速","盘旋召唤护航队","紧密纵列推进","装甲减伤，投放子机","冲击城墙或附近设施","被击落后释放子机","重甲巨舰，投放蜂群","左右变向飞行","周期隐形，短暂显形","持续恢复耐久","大幅横移闪避","周期隐形，召唤幻影","远距离轰炸城墙","额外能量护盾","厚重装甲","瞄准防御塔投弹","轰炸设施并召唤战机","跃迁突进","制造镜像僚机","重甲空中火力平台","连续投放增援","护盾、主炮和最终冲锋",
	"击落掉落额外 35 金币","间歇收翼俯冲，突然加速","受击后横向变轨脱离火线","友军越密集，移动越快","定期修复附近受损僚机","瞄准防御塔，红线预警后俯冲自毁","间歇瘫痪最近的防御塔","靠近铸金塔偷金币，击落追回","掩护僚机，迫使单体塔优先瞄准","坠毁时震伤附近塔，远程截杀","全程隐形，只有侦测塔能揭露","冻结附近炮塔，拖慢攻击","掩护附近僚机隐身，雷达可揭露","窃取指挥能量，击落夺回","未被扫描时加速突进","给周围僚机补充能量盾","进入地热口上方后加速并恢复","优先轰炸造价最高的防御塔","清除附近友军的灼烧与腐蚀","坠毁后爆炸，波及其他敌机","首次濒死回跳，时域可阻止","周期解冻附近编队，解除减速","无视力场，撞墙造成重创","周期召唤高速机，封舱可阻止","锁定侦测塔俯冲，命中时范围瘫痪","沿密集塔列横向投弹，飞离战场"]
const COST = [50,65,95,90,125,105,130,115,145,150,150,60,140,145,120,165,165,180,110,190,160,210,230,245,300,70,
	85,15,45,85,90,130,85,105,100,115,145,120,130,145,140,145,160,135,145,175,150,170,180,165,235]
const RANGE = [2.9,2.6,2.7,2.9,3.5,3.8,2.6,2.1,3.0,3.2,3.6,4.5,3.3,3.2,2.8,5.2,3.6,4.0,3.8,6.0,3.2,3.9,6.0,7.5,32.0,0.0,
	2.2,0,0,3.6,2.7,3.4,3.1,3.4,3.1,3.6,3.5,4.6,3.5,3.6,3.1,3.2,5.3,3.3,4.6,3.7,3.7,4.1,5.1,4.2,6.5]
const DAMAGE = [13,9,5,6,30,25,18,24,17,14,14,0,15,9,0,46,9,35,0,95,9,29,44,115,100,0,
	0,0,0,16,8,48,12,12,10,16,20,16,18,17,12,23,65,52,21,25,21,28,28,18,45]
const CD = [0.93,1.06,0.21,1.22,1.9,1.04,0.95,1.65,1.25,1.28,1.05,1.0,1.5,1.15,1.0,1.9,0.19,0.95,1.25,0.85,1.26,1.22,1.3,2.3,6.6,10.0,
	0,0,0,0.88,2.4,2.5,1,1.3,1.6,1.1,1.05,0.98,1.1,1.1,1.23,1.4,2.4,1.75,1.18,1.5,0.95,1.62,1.39,0.8,1.47]
const TINT = ["ffb450","ff6689","6bd4ff","6afaff","ff814c","f3d47d","ff612d","73cfff","6ca1ff","6bfab8","c780ff","89ffff","8deb56","b581ff","ffe9b0","ffad74","ff5352","59b7ff","70f0b0","ffd566","86efff","ff8fd9","57e6ff","faec92","baffff","ffca49",
	"ff874a","f0c266","70ecff","ffce56","65e7ce","a1e9ff","ffa77d","ebb877","71bcff","f19377","c8a7ff","f4ef96","52edd4","b6faff","49bdff","b0e599","8bd3ff","fb7644","ffc360","9fbaff","ff799b","94b5ff","78ffbd","72dfed","ffde8b"]
const SKILL = ["极寒风暴","天穹轰炸","冰晶屏障","时间凝滞","紧急维修"]
const PRICE = [35,50,40,45,40]
const EXPLAIN = ["指定区域冻结 6 秒","指定区域造成高额伤害","城墙无敌 10 秒","全部敌机减速 12 秒","恢复 25 点城墙耐久"]
const TECH = ["机械","元素","防御","经济"]
const BONUS = ["每级射击间隔缩短 4%","每级元素效果增强 10%","每级城墙耐久增加 5","每级初始金币增加 20"]
const PRIORITY = ["最近","最强","最快","近墙"]
const ACH = ["初次守望","固若金汤","冰封万里","钢铁风暴","黎明守护者","永不陷落"]
const ACH_DESC = ["首次通关","一场战斗无伤通关","累计冻结 1000 架敌机","同时部署 20 座步枪塔","守住冰城之心","无尽模式守住 100 波"]

# IDs 0..24 are stable in existing profiles, map data and artwork.
const MINT=25
const ORDER=[
	0,MINT,1,29,2,BOMB,3,30,31,32,4,
	RAFT,5,33,6,COVER,7,34,8,35,9,
	10,11,36,12,37,13,38,39,40,14,
	15,41,16,42,17,43,18,44,45,19,
	20,46,21,47,22,48,23,49,50,24
]
const BUILD_CD=[1.5,2.5,2.0,4.0,5.5,2.0,3.0,5.0,4.0,3.0,3.5,2.5,4.0,5.0,6.0,6.0,3.5,4.0,5.0,6.5,6.0,5.0,7.0,8.0,10.0,12.0,
	20,1,9,3.5,3.5,3.5,3.5,3.5,3.5,3.5,3.5,3.5,5,5,5,5,5,5,5,5,5,5,5,5,5]

static func unlock_level(t:int) -> int:
	return maxi(1,ORDER.find(t)-1) if t!=0 else 0

static func new_towers(level:int) -> Array:
	return [MINT,1] if level==1 else [ORDER[level+1] if level>0 else 0]

static func chapter(level:int) -> int:
	return clampi(floori(level/float(PER_CHAPTER)),0,4)

static func size_at(level:int) -> Vector2i:
	var c = chapter(level)
	return Vector2i(12+c*2,8+c)

static func label(level:int) -> String:
	return "%d-%d" % [chapter(level)+1,level%PER_CHAPTER+1]

static func footprint(t:int) -> int:
	return 2 if t in [4,15,19,22,23,24] else 1

static func blocks(level:int,endless:=false) -> Array:
	var sz = size_at(level)
	var result = thickets(level,endless)
	var rng = RandomNumberGenerator.new()
	rng.seed = 8967 + ENCOUNTER[level]*237
	var reserved=gaps(level,endless)+vents(level,endless)
	var count = 4+chapter(level)*2+ENCOUNTER[level]%5
	while result.size()<count:
		var p = Vector2i(rng.randi_range(0,sz.x-1),rng.randi_range(0,sz.y-1))
		if p not in reserved and p not in result and (p.y!=sz.y-1 or absf(p.x-sz.x*.5)>2): result.append(p)
	return result

static func default_profile() -> Dictionary:
	return {"version":3,"alloy":0,"blueprints":{},"stars":[],"gems":0,"unlocked":0,"tech":[0,0,0,0],"ach":[],"frozen":0,"best":[],"battle":{},"towers":[],"skills":[0,1,4],"seen":[]}
