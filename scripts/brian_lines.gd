class_name BrianLines
extends RefCounted
## Everything Beekeeper Brian says. He's an ornery old beekeeper: grumbles a
## lot, cares a lot, never mean to the player. Each entry is [text, face]:
## the portrait that fits the line (see Brian.FACE_MOOD for the full list).

# Brian hands over your first hive (David): he sets it down as he talks.
const INTRO := [
	["Heard you wanted to get into beekeepin'.", "skeptical"],
	["Name's [b]Brian[/b]. Been a beekeeper over fifty years. Probably forgot more than you've learned about the trade. But you look like a hard worker, so I'll help you get started. Here. Your first hive.", "proud"],
	["It's not the strongest hive in the world. You're gonna have to learn how to build 'em up. Keepin' bees alive is hard work. Don't make me regret this.", "stern"],
]


const RETURNING := [
	["Back again? Fine. The bees missed you. I didn't.", "eyeroll"],
	["Same meadow. Try not to feed the bear this time.", "sly"],
	["Hmph. Let's see if you remember anything I taught you.", "suspicious"],
]

# First time each word length pays off.
const FIRST_KIND := {
	"eggs": ["Eggs. She lays one in each cell, and in a few days it's a fat white larva the nurses feed round the clock.", "teaching"],
	"young": ["New bee. Young ones nurse the brood first, then they guard the door.", "teaching"],
	"worker": ["A forager. She'll bring home nectar and pollen till her wings wear out.", "wink"],
	"soldier": ["A guard. She sniffs every bee at the door and stings what don't belong.", "stern"],
	"nurse": ["A nurse bee.", "warm"],
	"comb": ["Fresh comb. Bees sweat wax to build it. Room for honey and brood.", "teaching"],
	"flower": ["Plant flowers close and your foragers don't wear themselves out.", "nostalgic"],
	"propolis": ["Propolis. Tree sap glue. They've shrunk the door down to a slit.", "proud"],
	"alarm": ["Alarm scent. Smells like bananas. Next critter gets the whole hive.", "mischief"],
	"heatball": ["They'll mob the next critter and shiver till it cooks. Heat ball.", "excited"],
	"queen": ["Royal jelly! Feed a larva enough of that, you get a queen.", "excited"],
}


const RELEASE_PROMPT := ["Every bee eats honey. Starin' at 'em won't make more. Let the foragers fly.", "pointing"]

# First-morning walkthrough. Brian nudges, but never gives away a word.
const TUT_WHY := [
	["A colony lives or dies by its numbers. More bees means more foragers.", "teaching"],
	["More foragers, more food for the hive. Pollen gets packed into [b]bee bread[/b] for the larvae, and nectar gets cured into honey.", "thinking"],
	["A strong, well-fed hive grows. Grow it enough, and you can split it and start a second one.", "proud"],
]
const TUT_SPELL := "Let's work on buildin' up that colony."

const TUT_SOLDIER := "Good. Those nurse bees take care of the queen and feed the larvae. A little older, they'll guard the door, then head out for pollen and nectar."

const TUT_HIVE := "The girls are already out foragin'. Have a look inside."
const TUT_INHIVE := "Brood in the middle, honey on the edges. That's how they like it."
const TUT_DAY := "Critters'll come for that honey. Stronger hives put up a stronger defense. You keep the colony growin'."

const COMBO := ["Bees love a hustler.", "thumbsup"]

const PLANTED := ["Good spot. Bees fly up to three miles for nectar, but they'd rather not. Can't blame 'em.", "impressed"]

const DAWN_TIMER := ["Mornin'.", "sleepy"]

const OUT_OF_HONEY := ["Pantry's bare. Bees don't fly in the dark. Let 'em out to forage.", "exasperated"]

const FIRST_ENEMY := {
	"yellowjacket": ["Yellowjacket! Watch the guards.", "angry"],
	"ant": ["Ants! Sting 'em before they get away.", "suspicious"],
	"raccoon": ["Raccoon! Don't let that raccoon get away.", "surprised"],
	"opossum": ["Opossum. That one'll sit and eat. Keep guards comin'.", "sigh"],
	"bear": ["BEAR! Everything you got!", "alarmed"],
}


const FIRST_STEAL := ["Hey! That's OUR honey!", "angry"]

const LOW_HONEY := ["Easy. They gotta eat tonight.", "worried"]

const HIVE_FALLEN := ["We lost a hive. Happens to the best of us. Keep the others standing.", "sad"]

const WAVE_ONE_DONE := [
	["Not bad. See all that? Your workers carried nectar home, and the hive turned it into honey. Real bees fan their wings to dry it out, then cap it with wax.", "proud"],
	["Now you've got more than one hive to look after. Keep 'em all fed.", "pointing"],
]

const VARROA := [
	["Mites! Open up, pull a brood frame.", "nervous"],
]


const HIVE_OPEN := [
	["Easy, easy. Open the hive slow. This here's a [b]Langstroth hive[/b]: boxes stacked up, frames hangin' inside like files in a drawer.", "stern"],
	["The bottom boxes are [b]deeps[/b]. That's where the [b]brood[/b] is, baby bees. The bees decide what goes where, not you.", "teaching"],
	["Real bees keep brood in the middle and honey around the edges and on top. Smart. Smarter than some beekeepers I know.", "chuckle"],
]
const FIRST_SUPER := ["A [b]honey super[/b]. Shorter box, goes on top. There's a queen excluder under it, a grate she's too big to squeeze through, so it's honey only up there.", "thinking"]
const FRAMES_FULL := ["Every frame's drawn. You want more comb, you need another box. Sell some honey and buy one at the shop.", "shrug"]

const SHOP_OPEN := ["Supply shop. Sell some honey at the market, buy boxes and whatever else the bees need. Don't sell so much you can't feed 'em. Bees eat honey every night.", "skeptical"]
const BEAR_FENCE := ["Electric fence. Best money a beekeeper in bear country ever spends. A bear hits that wire once and thinks real hard about it.", "sly"]

const QCELL_CAPPED := ["Queen cell's capped. Open her up.", "pointing"]

const SWARMED := ["Dang it. Waited too long. The new queen hatched, and the old one flew off with half the foragers. That's a [b]swarm[/b]. Catch the cell sooner next time.", "exasperated"]
const SWARM_READY := ["Bring that frame to an empty stand.", "teaching"]

const NO_DRONES := ["No drones? She flew out to mate and came home with nobody. She'll lay, but slow. Raise some [b]drones[/b] before the next split.", "confused"]
const SPLIT_DONE := [
	["There. Two hives from one.", "pleased"],
	["That's how you grow a bee yard, the old way. Split a strong hive, one at a time.", "proud"],
]
const QCELL_START := ["Royal jelly. They're raisin' a queen. Split 'em tomorrow.", "pleased"]
const NUC_PLACED := ["Store-bought nuc. Fine. Splits are free, though.", "skeptical"]
const GIFT_SUPER := [
	["Here. Your first super. On me.", "warm"],
	["Crowded bees swarm. Give 'em room up top for honey.", "teaching"],
]

const WIN := ["Well I'll be. You ran off a bear with a dictionary. ...I suppose you can come back tomorrow.", "laughing"]
const LOSE := ["Hmph. Bees don't quit, and neither do beekeepers. Dust yourself off and try again.", "determined"]

const HARVEST := ["Now that's capped honey. Wax caps mean it's dry enough to keep. Take what they can spare, and sell it. Never take their last frame, though. They gotta eat too.", "proud"]
const HONEY_BOUND := ["Honey-bound. Open up, pull a full frame.", "exasperated"]

const BEETLES := ["Beetles! Open up and squash 'em.", "angry"]

const ALARM_FIRED := ["Smell that? Bananas. That's [b]alarm pheromone[/b]. One guard calls it and the whole hive comes boilin' out.", "laughing"]
const HEAT_FIRED := ["Ha! [b]Heat ball![/b] They wrap that critter up and shiver till the critter cooks. Cooked.", "laughing"]


# The walkthrough ends after two words; everything else comes one idea a day.
const TUT_DONE := ["That's the job. Keep 'em growin'.", "warm"]

# Taught at dawn on the day each idea first matters (David: one length at a time).
const DAY_TIPS := {}   # gone: Brian shows things when they happen instead

const HIVE_ROOM := ["Full up. Better have a look inside.", "pointing"]

const STARVED := ["Some starved. Keep honey for 'em.", "sad"]

const QUEEN_QUEST := ["Full up. Before we add room, let's find the queen.", "pointing"]

const HATCHED := ["Overnight the brood hatched. Young bees start as nurses. Tomorrow they'll take the door and the field.", "pleased"]
const NO_QCELL := ["Royal jelly, but no brood frame to raise a queen on.", "grumpy"]
const NOT_MID_ATTACK := ["Not with critters about. Wait'll they're gone.", "alarmed"]
