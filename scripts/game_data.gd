class_name GameData
extends RefCounted
## Tunable numbers, enemy stats, the 10-wave Backyard Meadow run, and the
## field guide text. Kept in one place so balance passes touch one file.

# --- Colony -----------------------------------------------------------------
const START_HONEY := 30.0
const START_BEES := {"soldier": 3, "worker": 2}  # a small colony to start, so day 1 is survivable
# A hive is a stack of Langstroth boxes. Deeps hold brood or honey frames,
# honey supers (above a queen excluder) hold honey only. Each 3-letter word
# draws out wax comb on the next empty frame.
const FRAMES_PER_BOX := 8
const HONEY_PER_HONEY_FRAME := 10.0   # storage from a drawn honey frame
const ALARM_STINGS := {9: 4, 10: 6}   # stings each nearby attacker takes per alarm call
const ALARM_RANGE := 230.0
const HEATBALL_BOSS := 300.0     # a heat ball can't cook a bear, but it hurts
const HARVEST_PRICE := 2          # $ per honey from a harvested capped frame (market pays $1)
const HONEY_BOUND := 0.95         # this full, the queen has nowhere to lay
const BEETLE_CHANCE := 0.3        # per hive each dawn from BEETLE_DAY on, if none yet
const BEETLE_DAY := 3
const BEETLE_DRAIN := 0.12        # honey per second each beetle frame spoils in daytime
const BEETLE_COST := 2.0          # honey to squash and trap them
const HONEY_PER_BROOD_FRAME := 5.0    # brood frames keep a honey arc on top
const MAX_DEEPS := 2
const MAX_SUPERS := 2
# Starting deep: frame uses left to right, and how many are drawn (centre out).
const START_FRAMES := ["honey", "honey", "brood", "brood", "honey", "honey", "honey", "honey"]
const START_DRAWN := [1, 2, 3, 4, 5]  # drawn at the start: 2 brood + 3 honey = 40 storage
# A new deep comes set up the way bees build: brood in the middle, honey outside.
const NEW_DEEP_FRAMES := ["honey", "brood", "brood", "brood", "brood", "brood", "brood", "honey"]
const NEW_HIVE_DRAWN := [1, 2, 3, 4]  # a fresh swarm: 2 brood + 2 honey frames
# The colony is the hive's health (David: honey is food, not health).
const BEE_LIFE := 6.0         # harm to the colony that costs one bee
const FOOD_PER_BEE := 0.3     # honey each bee eats overnight; short = bees starve
const MAX_HIVES := 4              # prototype: one hive per slot on the map
const BASE_WORKER_CAP := 3        # + drawn brood frames
const BASE_SOLDIER_CAP := 3       # + drawn brood frames
const TOWERS_PER_HIVE := 2
const SPLIT_BROOD_FRAMES := 2     # frames a split takes from the parent hive
const SPLIT_HONEY_FRAMES := 2
const NUC_BROOD_FRAMES := 3        # a store-bought nucleus colony
const NUC_HONEY_FRAMES := 2
const NUC_HONEY := 15.0
# A new queen flies out to mate with drones before she lays. Each drone she
# meets (up to DRONES_FOR_MATING) makes her lay faster; with none she lays at
# POOR_MATING_LAYING of the normal rate.
const DRONES_FOR_MATING := 3
const POOR_MATING_LAYING := 0.4

const SHUFFLE_COST := 1.0
const HINT_COST := 5.0
const MITE_CHECK_COST := 6.0
const SAFETY_FLOOR := 0.10        # spends never take a hive's last 10% of cap

const WORKER_SPEED := 120.0
const WORKER_GATHER_TIME := 1.6
const WORKER_HP := 10.0
const NECTAR_PER_TRIP := 1.0
const WAVE_END_BONUS_HONEY := 4.0

const SOLDIER_SPEED := 210.0
const SOLDIER_STING := 32.0
const SOLDIER_GUARD_RANGE := 170.0
const REHATCH_INTERVAL := 6.0
const REHATCH_COST := 2.0
const NURSE_SPEEDUP := 0.5        # each nurse: re-hatch 50% faster during waves
# Between waves each nurse re-hatches one fallen soldier for free.

const TOWER_RANGE := 190.0
const TOWER_DAMAGE := 8.0
const TOWER_DAMAGE_PER_LEVEL := 4.0
const TOWER_FIRE_INTERVAL := 1.0

# Words spelled during a wave give half output: two words make one unit.
const WAVE_PHASE_FRACTION := 0.5
## Honey each word's bees or wax cost to raise. Honey only comes back in
## during the day (the wave), when foragers bring in nectar. Pangrams are free:
## the colony raises a queen on its own.
const WORD_COST := {"young": 1.0, "soldier": 3.0, "worker": 2.0, "nurse": 3.0, "comb": 3.0, "flower": 2.0, "propolis": 3.0, "alarm": 4.0, "heatball": 5.0, "queen": 0.0}

# --- The day cycle: dawn (timed, hive work and shopping), day (foraging and
# attacks, spelling the whole time), dusk (report, market, new letters).
const DAWN_TIME := 15.0          # seconds of early morning; the day starts on its own
const EARLY_CASH_EVERY := 5.0    # $1 for every this many seconds of dawn skipped
const DAY_MIN := 150.0           # the day lasts at least this long
const FIRST_SPAWN := 60.0       # a quiet first minute each day to find words
const DAY_SPAWN_FRACTION := 0.75 # attackers arrive over this part of the day
const WARN_TIME := 8.0           # seconds of warning before an attacker shows up
const FREE_PUZZLE_AT := 0.7      # letters picked this clean are replaced free
const COMBO_WINDOW := 6.0        # seconds between words to keep a combo going
const COMBO_MAX := 5
const PANGRAM_CASH := 25
const GOAL_CASH := 5
const SEASON := "Spring"
# What's really in bloom each season (David: goldenrod is a fall flower).
# Dandelion, purple deadnettle, apple blossom: early to mid spring.
# White clover: late spring into summer.
# Yellow star-thistle: June to fall. Goldenrod: late summer and fall.
const BLOOMS := {
	"Spring": ["dandelion", "purple_deadnettle", "apple_tree", "clover"],
	"Summer": ["clover", "star_thistle"],
	"Fall": ["goldenrod", "star_thistle"],
}

# --- Shop (build phase) ----------------------------------------------------------
# Honey sells for cash; cash buys real beekeeping supplies.
# scope: "hive" = applies to the selected hive, "apiary" = every hive.
const HONEY_PRICE := 1.0          # cash per unit of honey sold
const SHOP := [
	{"id": "deep", "name": "Deep hive body", "price": 15, "scope": "hive", "once": false,
	 "desc": "A tall box of 8 frames for brood (and some honey). More brood means more bees. Up to 2 per hive."},
	{"id": "super", "name": "Honey super", "price": 10, "scope": "hive", "once": false,
	 "desc": "A shallow box of 8 frames that sits on top, just for honey. More supers hold more honey."},
	{"id": "sugar_syrup", "name": "Sugar syrup", "price": 8, "scope": "hive", "once": false,
	 "desc": "1:1 sugar water. Bees turn it into wax and draw out an empty frame, plus a little honey."},
	{"id": "pollen_patty", "name": "Pollen patty", "price": 12, "scope": "hive", "once": false,
	 "desc": "Protein for raising brood. Hatches a forager and a guard bee (if there's room)."},
	{"id": "entrance_reducer", "name": "Entrance reducer", "price": 10, "scope": "hive", "once": true,
	 "desc": "A smaller door is easier to guard. Thieves steal half as much from this hive."},
	{"id": "ant_moat", "name": "Ant moat stand", "price": 14, "scope": "hive", "once": true,
	 "desc": "Hive legs stand in cups of water. Ants can't climb up to this hive."},
	{"id": "mite_treatment", "name": "Oxalic acid mite treatment", "price": 15, "scope": "apiary", "once": false,
	 "desc": "Kills varroa mites on every worker now, and keeps them off for the next wave."},
	{"id": "wasp_trap", "name": "Yellowjacket trap", "price": 18, "scope": "hive", "once": true,
	 "desc": "A bait trap by the hive catches a yellowjacket every few seconds."},
	{"id": "nuc", "name": "Nuc colony", "price": 90, "scope": "apiary", "once": false,
	 "desc": "A starter hive: 5 frames of bees, brood and honey with a mated queen. Quicker than a split, but splits are free."},
	{"id": "new_queen", "name": "Mated queen (mail order)", "price": 60, "scope": "apiary", "once": false,
	 "desc": "Beekeepers really do buy queens by mail. Use her to split a hive into an empty stand."},
	{"id": "bear_fence", "name": "Electric bear fence", "price": 150, "scope": "apiary", "once": true,
	 "desc": "A solar-powered fence around the bee yard. Bears and opossums get a nasty shock and barely eat."},
]
const SUGAR_SYRUP_HONEY := 4.0
const WASP_TRAP_INTERVAL := 4.0
const WASP_TRAP_RANGE := 150.0
const FENCE_SHOCK_DPS := 45.0       # damage per second to eaters at a fenced hive
const FENCE_EAT_FACTOR := 0.25      # what they still manage to eat and smash

# --- Enemies ----------------------------------------------------------------
# behavior: raider (hunts bees), thief (grabs honey and runs), eater (eats at hive)
const ENEMIES := {
	"yellowjacket": {
		"name": "Yellowjacket", "hp": 20.0, "speed": 95.0, "flying": true,
		"behavior": "raider", "bite": 4.0, "radius": 11.0,
	},
	"ant": {
		"name": "Ant", "hp": 7.0, "speed": 38.0, "flying": false,
		"behavior": "thief", "steal": 1.5, "radius": 6.0,
	},
	"raccoon": {
		"name": "Raccoon", "hp": 85.0, "speed": 48.0, "flying": false,
		"behavior": "thief", "steal": 8.0, "radius": 20.0,
	},
	"opossum": {
		"name": "Opossum", "hp": 170.0, "speed": 27.0, "flying": false,
		"behavior": "eater", "eat": 3.0, "smash": 0.0, "radius": 19.0,
	},
	"bear": {
		"name": "Black bear", "hp": 1800.0, "speed": 19.0, "flying": false,
		"behavior": "eater", "eat": 4.0, "smash": 4.0, "radius": 38.0, "boss": true,
	},
}
const ANT_COLUMN_SIZE := 4

# --- Waves ------------------------------------------------------------------
# Each group: enemy kind, count, edge ("left", "right", "top", "any").
# "ant" groups spawn as columns of ANT_COLUMN_SIZE ants each.
const WAVES := [
	{"groups": []},   # day 1: no critters, just build up the colony (David)
	{"groups": [["yellowjacket", 1, "top"]]},
	{"groups": [["yellowjacket", 2, "any"]]},
	{"groups": [["ant", 1, "left"], ["yellowjacket", 2, "top"]]},
	{"groups": [["raccoon", 1, "left"], ["yellowjacket", 3, "top"]]},
	{"groups": [["ant", 2, "any"], ["yellowjacket", 4, "any"]], "hazard": "varroa"},
	{"groups": [["opossum", 1, "right"], ["raccoon", 1, "left"], ["yellowjacket", 4, "top"]]},
	{"groups": [["raccoon", 2, "any"], ["ant", 2, "any"], ["yellowjacket", 6, "any"]]},
	{"groups": [["opossum", 2, "any"], ["raccoon", 2, "any"], ["yellowjacket", 6, "top"]], "hazard": "varroa"},
	{"groups": [["bear", 1, "top"], ["yellowjacket", 6, "any"], ["ant", 2, "any"]], "boss": true},
]
# Enemy health grows each wave: hp * (1 + HP_GROWTH * wave_index).
const HP_GROWTH := 0.1
const SPAWN_WINDOW := 35.0  # seconds over which a wave's enemies trickle in

const VARROA_INITIAL_FRACTION := 0.5  # share of workers infested when mites arrive
const VARROA_DRAIN := 0.25            # worker hp lost per second while infested
const VARROA_SPREAD_INTERVAL := 5.0

# --- Field guide -------------------------------------------------------------
# Facts written for all ages. Sources to check before release: university
# extension services (e.g. Penn State, UF/IFAS) and beekeeping associations.
const GUIDE := {
	"honey": {
		"title": "How bees make honey",
		"text": "Worker bees sip nectar from flowers and carry it home in a honey stomach. In the hive they pass it bee to bee, adding enzymes, then fan their wings to dry it out. When it is thick enough they seal it under wax caps.",
		"wave_line": "Your workers just did what real bees do: forage, pass, fan, and cap.",
	},
	"bees_eat": {
		"title": "Honey is bee food",
		"text": "Bees don't make honey for us. It's their food. Nectar and honey give them energy to fly, keep warm and raise young. A colony needs plenty stored to get through a rainy spell, and through winter it may eat 60 pounds or more. Beekeepers only harvest the extra.",
		"wave_line": "Honey is the colony's food. Beekeepers take only the extra.",
	},
	"age_jobs": {
		"title": "Every worker has a job",
		"text": "There are no soldier bees. All the bees you raise are worker bees, and a worker's job changes as she ages: she cleans cells first, then nurses larvae, builds comb, guards the entrance, and finally forages for nectar and pollen in her last weeks.",
		"wave_line": "Workers change jobs with age: nurse, builder, guard, then forager.",
	},
	"sting": {
		"title": "Why a stinging bee dies",
		"text": "A honey bee's stinger has tiny barbs. In thick skin like ours it gets stuck, and when the bee pulls away part of its body tears off, so it dies. Only female bees have stingers.",
		"wave_line": "Real honey bee stingers have barbs, so a sting into skin costs the bee its life.",
	},
	"queen": {
		"title": "Queens, drones, and swarms",
		"text": "A new queen flies out to mate with drones, the male bees, which do no other work. She mates with a dozen or more on one flight and stores their sperm for life, so a poorly mated queen lays poorly forever. Colonies multiply by swarming: the old queen leaves with thousands of workers to find a new home.",
		"wave_line": "Swarming is how a colony becomes two colonies.",
	},
	"swarm": {
		"title": "Royal jelly and queen cells",
		"text": "Any fertilized egg can become a queen. Nurse bees build a big, peanut-shaped cell hanging off the comb and flood the larva with royal jelly, a rich food from glands in their heads. Fed only that, she grows into a queen in about 16 days instead of a worker in 21. Beekeepers watch for capped queen cells: it means the colony is about to swarm, so they split the hive first.",
		"wave_line": "A larva fed only royal jelly becomes a queen.",
	},
	"beetle": {
		"title": "Small hive beetles",
		"text": "Small hive beetles are dark, flat beetles from Africa that now live in many beehives worldwide. Their larvae tunnel through honey comb and make the honey ferment and run out of the cells (\"slime out\"). Strong colonies chase them into corners. Beekeepers use oil traps between frames and keep colonies strong.",
		"wave_line": "Beetle larvae spoil honey; strong colonies keep them in check.",
	},
	"propolis": {
		"title": "Propolis",
		"text": "Bees collect sticky resin from tree buds and mix it with wax to make propolis, \"bee glue\". They seal cracks with it and can narrow the hive entrance to a slit that's easy to guard. It also fights germs: colonies with a propolis lining stay healthier.",
		"wave_line": "Bees glue their home shut with tree resin.",
	},
	"alarm": {
		"title": "Alarm pheromone",
		"text": "When a guard stings, she releases alarm pheromone (it smells a bit like bananas) and fans it from the entrance. Every bee that smells it gets ready to fight and heads for the attacker. That's why one sting is often followed by many.",
		"wave_line": "One sting's alarm scent calls the whole colony to fight.",
	},
	"heatball": {
		"title": "Heat balling",
		"text": "When a giant hornet attacks, Japanese honey bees mob it in a tight ball of hundreds of bees and shiver their flight muscles. The ball heats to about 46 C (115 F): just hot enough to cook the hornet, while the bees survive. Some honey bees also smother hornets this way.",
		"wave_line": "Bees can cook a hornet with body heat.",
	},
	"harvest": {
		"title": "Harvesting honey",
		"text": "Beekeepers take only capped honey: the wax caps mean the bees have dried the nectar to under about 18% water, so it won't ferment. A crowded, honey-bound hive has no empty cells for the queen to lay in, which can push the colony to swarm, so taking full frames helps the bees too. Good beekeepers always leave enough honey for the bees to get through winter.",
		"wave_line": "Only capped honey is ready to harvest.",
	},
	"langstroth": {
		"title": "The Langstroth hive",
		"text": "Most beekeepers use boxes with removable wooden frames, a design Lorenzo Langstroth patented in 1852. He noticed bees leave a gap of about a centimetre (\"bee space\") between combs, so frames spaced just right can be lifted out without tearing comb. Deep boxes at the bottom hold the brood nest. Shorter honey supers go on top, above a queen excluder whose gaps let workers through but not the bigger queen.",
		"wave_line": "Movable frames let beekeepers check on a colony without wrecking it.",
	},
	"nurse": {
		"title": "Nurse bees",
		"text": "A worker bee's job changes with age. In roughly her first two weeks as an adult she is a nurse: she makes protein-rich brood food (including royal jelly) in glands in her head and feeds the larvae, visiting each one many times a day. Only later does she fly out to forage.",
		"wave_line": "Young workers nurse the brood before they ever leave the hive.",
	},
	"dandelion": {
		"title": "Dandelion",
		"text": "Each dandelion \"flower\" is really a cluster of 100 or more tiny florets. Dandelions bloom early in spring, when little else does, so they give bees pollen and nectar just as colonies start to grow. Leaving some in a lawn feeds the bees.",
		"wave_line": "Dandelions feed bees in early spring when food is scarce.",
	},
	"purple_deadnettle": {
		"title": "Purple deadnettle",
		"text": "Purple deadnettle is a little mint-family weed with purple-topped leaves. It's not a stinging nettle at all, hence \"dead\". It blooms in very early spring, sometimes before the snow is gone, so it's one of the first meals of the year for bees.",
		"wave_line": "One of the first spring meals for bees.",
	},
	"apple_tree": {
		"title": "Apple blossom",
		"text": "Most apple varieties can't pollinate themselves: they need pollen from a different variety. Bees carry it from tree to tree, and orchards rent hives every spring just for the few weeks the trees are in bloom. A well-pollinated flower makes a bigger, rounder apple.",
		"wave_line": "Orchards rent hives so bees can set the apple crop.",
	},
	"clover": {
		"title": "White clover",
		"text": "White clover is a classic honey plant. Each round head is made of dozens of small flowers, and it makes a light, mild honey. A lawn with clover in it is a lawn that feeds bees.",
		"wave_line": "Clover lawns make light, mild honey.",
	},
	"goldenrod": {
		"title": "Goldenrod",
		"text": "Goldenrod blooms in late summer and fall, and bees use it to fill the hive before winter. It often gets blamed for hay fever, but its pollen is heavy and carried by insects; ragweed, which blooms at the same time, is the real culprit.",
		"wave_line": "Goldenrod helps colonies store honey for winter.",
	},
	"star_thistle": {
		"title": "Yellow star-thistle",
		"text": "Yellow star-thistle is a spiny weed from Europe and Asia that has spread across western US rangeland, where ranchers fight it. But it blooms through dry summers, and beekeepers prize the pale, mild honey it makes. Same plant, very different reputation.",
		"wave_line": "A weed to ranchers, a honey plant to beekeepers.",
	},
	"fireweed": {
		"title": "Fireweed",
		"text": "Fireweed gets its name because it is one of the first plants to grow back after a forest fire or logging. Its tall pink spikes fill clearings for years afterward, and in the Pacific Northwest and Alaska bees turn it into a very pale, delicate honey.",
		"wave_line": "Fireweed moves into clearings after fires, and bees follow it.",
	},
	"blackberry": {
		"title": "Wild blackberry",
		"text": "Blackberry brambles grow thick along forest edges and clearings. Their white flowers are full of nectar, and many beekeepers count on them for an early-summer honey crop. Every berry starts as a flower a bee visited.",
		"wave_line": "Every blackberry started as a flower a bee visited.",
	},
	"sunflower": {
		"title": "Sunflower",
		"text": "A sunflower head is not one flower but hundreds to thousands of tiny ones packed in a spiral. Bees work them from the outside in over several days, collecting nectar and pollen. Sunflower honey is bright gold and crystallizes quickly.",
		"wave_line": "One sunflower head holds hundreds of tiny flowers.",
	},
	"alfalfa": {
		"title": "Alfalfa",
		"text": "Alfalfa flowers are booby-trapped: when a bee lands, a spring-loaded part snaps up and whacks it with pollen. Honey bees soon learn to sip nectar from the side to avoid the smack, so alfalfa seed farmers also raise alfalfa leafcutter bees, which don't mind getting bonked.",
		"wave_line": "Alfalfa flowers smack bees with pollen. Clever bees sneak in from the side.",
	},
	"buckwheat": {
		"title": "Buckwheat",
		"text": "Buckwheat flowers give most of their nectar in the morning, so bees crowd it early and drift off by afternoon. The honey is nearly black, with a strong molasses taste that people either love or hate.",
		"wave_line": "Buckwheat makes dark, molasses-strong honey.",
	},
	"blueberry": {
		"title": "Highbush blueberry",
		"text": "Blueberry flowers are little bells that hang upside down, with pollen locked inside. Bumble bees \"buzz pollinate\": they grab the flower and vibrate their flight muscles to shake the pollen out. Honey bees can't buzz, but there are so many of them that blueberry growers still rent hives each spring.",
		"wave_line": "Bumble bees shake pollen out of blueberry bells by buzzing.",
	},
	"watermelon": {
		"title": "Watermelon",
		"text": "Each watermelon vine has separate male and female flowers, and pollen has to be carried from one to the other. A female flower needs many bee visits (around a thousand pollen grains) to make a full, sweet melon. Too few visits and the melon comes out small or lopsided.",
		"wave_line": "A lopsided watermelon is a flower that didn't get enough bee visits.",
	},
	"holly": {
		"title": "American holly",
		"text": "Holly trees are either male or female, and only females grow the red berries we use at Christmas. In late spring both make tiny white flowers, and bees and other insects carry pollen from male trees to female ones. No bees in May, no berries in December.",
		"wave_line": "No bees in spring, no holly berries at Christmas.",
	},
	"almond": {
		"title": "California almonds",
		"text": "Almost all of America's almonds grow in California's Central Valley, and almond flowers need bees to make nuts. Every February beekeepers truck in around two million hives from all over the country, about two per acre. It is the largest managed pollination event on Earth.",
		"wave_line": "About two million hives travel to California's almonds every February.",
	},
	"orange": {
		"title": "Florida orange blossom",
		"text": "Orange blossoms smell sweet and make one of the most famous honeys in America. But a disease called citrus greening, spread by a tiny insect, has cut Florida's orange harvest sharply, and with it the orange blossom honey crop. Healthy groves and healthy bees go together.",
		"wave_line": "Citrus greening has made Florida orange blossom honey scarce.",
	},
	"saw_palmetto": {
		"title": "Saw palmetto",
		"text": "Saw palmetto is a low, spiky native palm that covers huge areas of Florida. In spring it sends up creamy flower spikes that bees love, and saw palmetto honey is a Florida specialty with a rich, slightly smoky taste.",
		"wave_line": "Saw palmetto honey is a Florida specialty.",
	},
	"vetch": {
		"title": "Vetch",
		"text": "Vetch is a purple-flowered legume that farmers plant as a cover crop between rows of orchards and fields. It feeds the soil with nitrogen, holds it against erosion, and gives bees something to eat before and after the main crop blooms.",
		"wave_line": "Cover crops like vetch feed bees between big blooms.",
	},
	"yellowjacket": {
		"title": "Yellowjacket",
		"text": "Yellowjackets are wasps, not bees. They hunt insects, including honey bees, and late in summer they raid weak hives for honey and larvae.",
		"wave_line": "Yellowjackets hunt bees to feed their own young.",
	},
	"ant": {
		"title": "Ants",
		"text": "Many ants love sugar and will march into a hive to carry off honey. Strong colonies guard the entrance and push them out.",
		"wave_line": "A strong colony guards its entrance against ant raids.",
	},
	"raccoon": {
		"title": "Raccoon",
		"text": "Raccoons are clever climbers with nimble hands. They pry at hives for honey, brood (bee larvae), and the bees themselves.",
		"wave_line": "Raccoons are after larvae as much as honey.",
	},
	"opossum": {
		"title": "Opossum",
		"text": "The opossum is North America's only marsupial (it carries babies in a pouch) and eats almost anything, from insects to fruit. In real life the skunk is the bigger night-time pest, scratching at hive entrances to eat the guard bees that come out.",
		"wave_line": "Opossums eat almost anything. Real beekeepers worry more about skunks at night.",
	},
	"varroa": {
		"title": "Varroa mite (real danger)",
		"text": "Varroa mites are tiny parasites that ride on bees and feed on them, spreading viruses. They are one of the biggest threats to honey bees worldwide. Beekeepers check their hives for mites, and some bees groom them off each other.",
		"wave_line": "Varroa is one of the biggest threats to honey bees. Checking hives for mites saves colonies.",
	},
	"bear": {
		"title": "Black bear",
		"text": "Black bears really do raid beehives, but they are after the protein-rich larvae as much as the honey. Beekeepers in bear country protect hives with electric fences.",
		"wave_line": "Bears want the larvae as much as the honey.",
	},
}
