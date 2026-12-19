class_name BrianLines
extends RefCounted
## Everything Beekeeper Brian says. He's an ornery old beekeeper: grumbles a
## lot, cares a lot, never mean to the player. Each entry is [text, mood].
## Moods: grumpy, pleased, alarmed.

const INTRO := [
	["Well, look who finally showed up. Name's [b]Brian[/b]. Been keepin' bees since before your folks were born, and I don't repeat myself. Much.", "grumpy"],
	["Every critter in this meadow wants our honey. We stop 'em with [b]words[/b]. Don't look at me like that, it works.", "grumpy"],
	["Tap the letters to spell a word, then hit [b]Enter[/b]. Three letters or more, and it [b]has[/b] to use the gold one in the middle. Go on. I'm not gettin' any younger.", "grumpy"],
	["Up before the sun, like a real beekeeper. Mornin's for spellin' and fixin' hives. Every word costs honey, so spend it smart.", "pleased"],
]

const RETURNING := [
	["Back again? Fine. The bees missed you. I didn't.", "grumpy"],
	["Same meadow, new letters. Try not to feed the bear this time.", "grumpy"],
	["Hmph. Let's see if you remember anything I taught you.", "grumpy"],
]

# First time each word length pays off.
const FIRST_KIND := {
	"comb": ["Three letters draws [b]wax comb[/b] on an empty frame. Honey frames hold honey, brood frames raise more bees. Tap the hive twice to look inside. Boring? Sure. So's a full pantry, till winter.", "pleased"],
	"worker": ["Five letters hatches a [b]worker[/b]. During a wave she'll fly out to the flowers for nectar and turn it into honey. Hardest workers in the meadow. Present company excluded.", "pleased"],
	"soldier": ["Four letters gets you a [b]soldier[/b]. She stings once and that's it for her, same as real honey bees. Brave little things. Don't waste 'em.", "pleased"],
	"nurse": ["Six letters? That's a [b]nurse bee[/b]. Young workers feed the babies in the brood frames. More nurses, more soldiers hatchin' back after a fight. And they don't eat my honey doin' it.", "pleased"],
	"flower": ["Seven letters plants a [b]flower[/b]. Real honey plants, mind you. Tap an open patch of meadow. Closer nectar, shorter trips, more honey.", "pleased"],
	"tower": ["Eight letters or more? Well, well. That's a [b]Wax Cannon[/b]. Spell more long words and it gets meaner. Like me.", "pleased"],
	"queen": ["A [b]pangram[/b]! All seven letters! That's a new [b]queen[/b]. Now we can [b]split[/b] the hive and start a whole new colony.", "alarmed"],
}

const RELEASE_PROMPT := ["Every bee you raise eats honey. Can't make more by starin' at 'em. When you're done, hit [b]Start the day[/b] and let the foragers fly. Start early and I'll throw in a few bucks. Keep spellin' all day, too.", "grumpy"]

# First-morning walkthrough. Brian nudges, but never gives away a word.
const TUT_SPELL := "Start down there with the letters. Tap 'em to make [b]any three-letter word[/b], and it has to use the [b]gold one in the middle[/b]. Then hit [b]Enter[/b]. Wrong guesses cost nothin'."
const TUT_SOLDIER := "See that? Three letters drew a frame of [b]wax comb[/b] in the hive. Comb holds honey. Now [b]any four-letter word[/b] makes a [b]soldier[/b] to guard it. Center letter, same as before."
const TUT_HIVE := "The card by your hive counts your honey and bees. Five letters make workers, six make nurses. Now tap [b]Open hive[/b] up top and have a look inside."
const TUT_INHIVE := "Tap a box to pull out a frame. Brown tacks are brood, gold tacks are honey. Close the hive when you've had your look."
const TUT_START := "Every word costs honey, and honey only comes in once the bees fly. Hit [b]Start the day[/b] down there. Then keep spellin' all day."
const TUT_DAY := "See a red [b]![/b] at the edge? Trouble's comin' from there. Soldiers handle it, you keep spellin'. Seven letters plants a flower. That's the whole job. Go on."

const COMBO := ["Quick words in a row make a [b]combo[/b]. Bees love a hustler. Every combo word gives honey back.", "pleased"]

const PLANTED := ["Good spot. Bees fly up to three miles for nectar, but they'd rather not. Can't blame 'em.", "pleased"]

const DAWN_TIMER := ["Sun's comin' up. You get till it clears the trees to fuss with hives and shop. Then the bees fly whether you're ready or not.", "grumpy"]

const OUT_OF_HONEY := ["Pantry's bare. Bees don't fly in the dark and they don't fly for free. Hit [b]Start the day[/b] and they'll bring nectar home.", "grumpy"]

const FIRST_INVALID := [
	["That ain't a word. No harm done, the bees don't keep score. I do, but they don't.", "grumpy"],
]

const FIRST_ENEMY := {
	"yellowjacket": ["[b]Yellowjackets![/b] Wasps, not bees, and they hunt our girls. Soldiers near the hive will go after 'em.", "alarmed"],
	"ant": ["[b]Ants[/b]. They'll march in, grab honey, and run. Sting 'em before they reach the edge and you get the honey back.", "alarmed"],
	"raccoon": ["A [b]raccoon[/b]. Clever little bandit. Grabs a big pawful of honey and runs. Don't let it get away.", "alarmed"],
	"opossum": ["[b]Opossum[/b]. Slow as molasses, but it'll sit by the hive and eat till it's gone. Keep soldiers comin'.", "alarmed"],
	"bear": ["Told ya. [b]BEAR[/b]. She eats honey AND smashes boxes. Every soldier, every cannon, every word you got. Now!", "alarmed"],
}

const FIRST_STEAL := ["Hey! That's OUR honey! Soldiers stop thieves best. Get a few more four-letter words in there.", "alarmed"]
const LOW_HONEY := ["Honey's runnin' low. Remember, honey's your hive's health too. Spell some short words and quit spendin'.", "alarmed"]
const HIVE_FALLEN := ["We lost a hive. Happens to the best of us. Keep the others standing.", "grumpy"]

const WAVE_ONE_DONE := [
	["Not bad. See all that? Your workers carried nectar home, and the hive turned it into honey. Real bees fan their wings to dry it out, then cap it with wax.", "pleased"],
	["Now [b]tap a hive[/b] to pick where new bees go, and get spellin'. New letters every wave, so keep your eyes open.", "grumpy"],
]

const VARROA := [
	["Ugh. [b]Varroa mites[/b]. Nasty little bloodsuckers ride on the workers and make 'em sick. That's real, kid. Biggest pest honey bees have got.", "alarmed"],
	["Hit [b]Mite check[/b] before they spread. Real beekeepers check their hives for mites all the time. I check twice. Then once more.", "grumpy"],
]

const HIVE_OPEN := [
	["Easy, easy. Open it slow. This here's a [b]Langstroth hive[/b]: boxes stacked up, frames hangin' inside like files in a drawer.", "grumpy"],
	["The bottom boxes are [b]deeps[/b]. Keep your [b]brood[/b] there, that's baby bees, and the colony grows. Honey frames store honey. Tap a frame to switch it.", "pleased"],
	["Real bees keep brood in the middle and honey around the edges and on top. Smart. Smarter than some beekeepers I know.", "grumpy"],
]
const FIRST_SUPER := ["A [b]honey super[/b]. Shorter box, goes on top. There's a queen excluder under it, a grate she's too big to squeeze through, so it's honey only up there.", "pleased"]
const FRAMES_FULL := ["Every frame's drawn. You want more comb, you need another box. Sell some honey and buy one at the shop.", "grumpy"]

const SHOP_OPEN := ["Supply shop. Sell some honey at the market, buy boxes and whatever else the bees need. Don't sell so much you can't feed 'em. Honey's their health too.", "grumpy"]
const BEAR_FENCE := ["Electric fence. Best money a beekeeper in bear country ever spends. A bear hits that wire once and thinks real hard about it.", "pleased"]

const SWARM_READY := ["[b]Tap a glowing stand[/b]. We'll lift a couple frames of brood and a couple of honey out of the hive you've got selected, bees and all, and give 'em to the new queen. That's a [b]split[/b]. It's how beekeepers make two colonies outta one.", "pleased"]
const NO_DRONES := ["No drones? She flew out to mate and came home with nobody. She'll lay, but slow. Spell words with a [b]repeated letter[/b] to raise drones before the next split.", "worried"]
const SPLIT_DONE := ["There. New queen, her own brood, a little honey to get by. The old hive's lighter now, so build it back up. Takes a strong hive to make a split.", "pleased"]

const WIN := ["Well I'll be. You ran off a bear with a dictionary. ...I suppose you can come back tomorrow.", "pleased"]
const LOSE := ["Hmph. Bees don't quit, and neither do beekeepers. Dust yourself off and try again.", "grumpy"]
