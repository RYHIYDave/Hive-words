class_name BrianLines
extends RefCounted
## Everything Beekeeper Brian says. He's an ornery old beekeeper: grumbles a
## lot, cares a lot, never mean to the player. Each entry is [text, face]:
## the portrait that fits the line (see Brian.FACE_MOOD for the full list).

# Brian hands over your first hive (David): he sets it down as he talks.
const INTRO := [
	["Heard you wanted to get into beekeepin'.", "skeptical"],
	["Name's [b]Brian[/b]. Here. Your first hive.", "proud"],
	["Took me all spring to raise these girls. Keepin' bees alive is hard work. Don't make me regret this.", "stern"],
]


const RETURNING := [
	["Back again? Fine. The bees missed you. I didn't.", "eyeroll"],
	["Same meadow, new letters. Try not to feed the bear this time.", "sly"],
	["Hmph. Let's see if you remember anything I taught you.", "suspicious"],
]

# First time each word length pays off.
const FIRST_KIND := {
	"young": ["Three letters, a new bee. Nurses today, guards the door tomorrow.", "teaching"],
	"worker": ["Four letters, a forager. She brings home nectar.", "wink"],
	"soldier": ["Five letters, a guard. She stings whatever comes near.", "stern"],
	"nurse": ["A nurse bee.", "warm"],
	"comb": ["Six letters, fresh comb. Room for honey and brood.", "teaching"],
	"flower": ["Seven letters, a flower. Tap the meadow to plant your flower.", "nostalgic"],
	"propolis": ["Eight letters, propolis. Door's glued to a slit. No thieves today.", "proud"],
	"alarm": ["Nine or ten, an alarm call. The next critter gets stung.", "mischief"],
	"heatball": ["Eleven or more, a heat ball. The next critter gets cooked.", "excited"],
	"queen": ["Every letter! Royal jelly. A queen's growin'.", "excited"],
}


const RELEASE_PROMPT := ["Every bee you raise eats honey. Can't make more by starin' at 'em. When you're done, hit [b]Start the day[/b] and let the foragers fly. Start early and I'll throw in a few bucks. Keep spellin' all day, too.", "pointing"]

# First-morning walkthrough. Brian nudges, but never gives away a word.
const TUT_WHY := [
	["Words are how you keep bees here. Every word you spell raises a bee.", "teaching"],
	["More bees, more foragers. More foragers, more honey. Honey feeds 'em through the night.", "thinking"],
	["Keep 'em fed and strong, the hive grows. Grow it enough, you split it into a second hive.", "proud"],
]
const TUT_SPELL := "Tap the glowin' letters. This one's on me."

const TUT_SOLDIER := "Good! Now a longer one."

const TUT_HIVE := "Tap your hive any time to see its honey, bees and frames. Five letters get you a guard right away. Six draws new comb, once the frames fill up. The girls are already out foragin'. [b]Tap your hive twice[/b] to look inside."
const TUT_INHIVE := "Tap a box to pull out a frame. Brown tacks are brood, gold tacks are honey. Close the hive when you've had your look."
const TUT_DAY := "See a red [b]![/b] at the edge? Trouble's comin' from there. Guards handle the critters, you keep spellin'. Seven letters plants a flower. That's the whole job. Go on."

const COMBO := ["Quick words in a row make a [b]combo[/b]. Bees love a hustler. Every combo word gives honey back.", "thumbsup"]

const PLANTED := ["Good spot. Bees fly up to three miles for nectar, but they'd rather not. Can't blame 'em.", "impressed"]

const DAWN_TIMER := ["Mornin'.", "sleepy"]

const OUT_OF_HONEY := ["Pantry's bare. Bees don't fly in the dark and they don't fly for free. Hit [b]Start the day[/b] and they'll bring nectar home.", "exasperated"]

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
	["Now [b]tap a hive[/b] to pick where new bees go, and get spellin'. New letters every wave, so keep your eyes open.", "pointing"],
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
const SWARM_READY := ["Tap a glowin' stand.", "teaching"]

const NO_DRONES := ["No drones? She flew out to mate and came home with nobody. She'll lay, but slow. Spell words with a [b]repeated letter[/b] to raise drones before the next split.", "confused"]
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
const TUT_DONE := ["That's the job. Keep spellin'.", "warm"]

# Taught at dawn on the day each idea first matters (David: one length at a time).
const DAY_TIPS := {}   # gone: Brian shows things when they happen instead

const HIVE_ROOM := ["Full up. Tap the hive twice.", "pointing"]

const STARVED := ["Some starved. Keep honey for 'em.", "sad"]

const QUEEN_QUEST := ["Full up. Before we add room, let's find the queen. Tap the hive twice.", "pointing"]

const NO_QCELL := ["Royal jelly, but no brood frame to raise a queen on.", "grumpy"]
const NOT_MID_ATTACK := ["Not with critters about. Wait'll they're gone.", "alarmed"]
