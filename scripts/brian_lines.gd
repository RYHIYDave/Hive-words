class_name BrianLines
extends RefCounted
## Everything Beekeeper Brian says. He's an ornery old beekeeper: grumbles a
## lot, cares a lot, never mean to the player. Each entry is [text, face]:
## the portrait that fits the line (see Brian.FACE_MOOD for the full list).

const INTRO := [
	["Well, look who finally showed up. Name's [b]Brian[/b]. Been keepin' bees since before your folks were born, and I don't repeat myself. Much.", "skeptical"],
	["Every critter in this meadow wants our honey. We stop 'em with [b]words[/b]. Don't look at me like that, it works.", "stern"],
	["Tap the letters to spell a word, then hit [b]Enter[/b]. Three letters or more, and it [b]has[/b] to use the gold one in the middle. Go on. I'm not gettin' any younger.", "teaching"],
	["Up before the sun, like a real beekeeper. Mornin's for spellin' and fixin' hives. Every word costs honey, so spend it smart.", "proud"],
]

const RETURNING := [
	["Back again? Fine. The bees missed you. I didn't.", "eyeroll"],
	["Same meadow, new letters. Try not to feed the bear this time.", "sly"],
	["Hmph. Let's see if you remember anything I taught you.", "suspicious"],
]

# First time each word length pays off.
const FIRST_KIND := {
	"comb": ["Six letters draws [b]wax comb[/b] on an empty frame. You won't need it till the frames you've got fill up, but then you'll want it bad. Honey frames hold honey, brood frames make room for more bees.", "teaching"],
	"worker": ["Four letters gets you a [b]forager[/b], an old hand among the workers. Come daytime she'll fly out to the flowers for nectar and turn it into honey. Hardest workers in the meadow. Present company excluded.", "wink"],
	"young": ["Three letters raises a [b]new bee[/b]. Brand-new bees start out as [b]nurses[/b], feedin' the babies. Give her till mornin' and she'll be old enough to guard the door.", "teaching"],
	"soldier": ["Five letters gets you a [b]guard bee[/b] right now, an older girl straight to the door. No such thing as a soldier bee, they're all workers. The older girls take guard duty at the entrance. She stings once and that's it for her. Don't waste 'em.", "stern"],
	"nurse": ["Five letters raises a [b]nurse bee[/b]. Youngest workers in the hive, and they feed the babies in the brood frames. More nurses, more guards hatchin' back after a fight.", "warm"],
	"flower": ["Seven letters plants a [b]flower[/b]. Real honey plants, mind you. Tap an open patch of meadow. Closer nectar, shorter trips, more honey.", "nostalgic"],
	"propolis": ["Eight letters! The girls are gluin' the door down to a slit with [b]propolis[/b], tree resin and wax. No thief's gettin' in today.", "proud"],
	"alarm": ["Nine letters or more primes an [b]alarm call[/b]. Next critter that comes close, the guards fan alarm scent and every bee in the box goes after it. Ten letters, bigger mob.", "mischief"],
	"heatball": ["Eleven letters?! Now that's somethin'. The bees'll mob the next attacker in a [b]heat ball[/b] and shiver till it cooks. Real thing. I've seen it.", "excited"],
	"queen": ["A [b]pangram[/b]! The nurses are packin' a cell with [b]royal jelly[/b]. Any girl fed nothin' but that grows up a [b]queen[/b]. By mornin' it's capped, then we [b]split[/b] the hive.", "excited"],
}

const RELEASE_PROMPT := ["Every bee you raise eats honey. Can't make more by starin' at 'em. When you're done, hit [b]Start the day[/b] and let the foragers fly. Start early and I'll throw in a few bucks. Keep spellin' all day, too.", "pointing"]

# First-morning walkthrough. Brian nudges, but never gives away a word.
const TUT_SPELL := "Start down there with the letters. Tap 'em to make [b]any three-letter word[/b], and it has to use the [b]gold one in the middle[/b]. Then hit [b]Enter[/b]."
const TUT_SOLDIER := "See that? Three letters raised a [b]new bee[/b]. She'll nurse the babies today and guard the door tomorrow. Now [b]any four-letter word[/b] makes a [b]forager[/b] to fetch nectar. Center letter, same as before."
const TUT_HIVE := "Tap your hive any time to see its honey, bees and frames. Five letters get you a guard right away. Six draws new comb, once the frames fill up. The girls are already out foragin'. [b]Tap your hive twice[/b] to open it up and have a look inside."
const TUT_INHIVE := "Tap a box to pull out a frame. Brown tacks are brood, gold tacks are honey. Close the hive when you've had your look."
const TUT_DAY := "See a red [b]![/b] at the edge? Trouble's comin' from there. Guards handle it, you keep spellin'. Seven letters plants a flower. That's the whole job. Go on."

const COMBO := ["Quick words in a row make a [b]combo[/b]. Bees love a hustler. Every combo word gives honey back.", "thumbsup"]

const PLANTED := ["Good spot. Bees fly up to three miles for nectar, but they'd rather not. Can't blame 'em.", "impressed"]

const DAWN_TIMER := ["Mornin'. Quick look in the hives or a trip to the shop, then the sun's up and the bees fly whether you're ready or not.", "sleepy"]

const OUT_OF_HONEY := ["Pantry's bare. Bees don't fly in the dark and they don't fly for free. Hit [b]Start the day[/b] and they'll bring nectar home.", "exasperated"]

const FIRST_ENEMY := {
	"yellowjacket": ["[b]Yellowjackets![/b] Wasps, not bees, and they hunt our girls. Guard bees near the hive will go after 'em.", "angry"],
	"ant": ["[b]Ants[/b]. They'll march in, grab honey, and run. Sting 'em before they reach the edge and you get the honey back.", "suspicious"],
	"raccoon": ["A [b]raccoon[/b]. Clever little bandit. Grabs a big pawful of honey and runs. Don't let it get away.", "surprised"],
	"opossum": ["[b]Opossum[/b]. Slow as molasses, but it'll sit by the hive and eat till it's gone. Keep guards comin'.", "sigh"],
	"bear": ["Told ya. [b]BEAR[/b]. She eats honey AND smashes boxes. Every guard, every alarm call, every word you got. Now!", "alarmed"],
}

const FIRST_STEAL := ["Hey! That's OUR honey! Guard bees stop thieves best. Five letters puts a guard on the door right now.", "angry"]
const LOW_HONEY := ["Honey's runnin' low. Remember, the bees eat that honey every night. Run out and they starve. Quit spendin' for a bit.", "worried"]
const HIVE_FALLEN := ["We lost a hive. Happens to the best of us. Keep the others standing.", "sad"]

const WAVE_ONE_DONE := [
	["Not bad. See all that? Your workers carried nectar home, and the hive turned it into honey. Real bees fan their wings to dry it out, then cap it with wax.", "proud"],
	["Now [b]tap a hive[/b] to pick where new bees go, and get spellin'. New letters every wave, so keep your eyes open.", "pointing"],
]

const VARROA := [
	["Ugh. [b]Varroa mites[/b]. Nasty little bloodsuckers ride on the workers and make 'em sick. That's real, kid. Biggest pest honey bees have got.", "nervous"],
	["When the critters clear off, open the hive, pull a [b]brood frame[/b] and do a [b]mite check[/b] before they spread. Real beekeepers check their hives for mites all the time. I check twice. Then once more.", "determined"],
]

const HIVE_OPEN := [
	["Easy, easy. Open it slow. This here's a [b]Langstroth hive[/b]: boxes stacked up, frames hangin' inside like files in a drawer.", "stern"],
	["The bottom boxes are [b]deeps[/b]. Keep your [b]brood[/b] there, that's baby bees, and the colony grows. Honey frames store honey. Tap a frame to switch it.", "teaching"],
	["Real bees keep brood in the middle and honey around the edges and on top. Smart. Smarter than some beekeepers I know.", "chuckle"],
]
const FIRST_SUPER := ["A [b]honey super[/b]. Shorter box, goes on top. There's a queen excluder under it, a grate she's too big to squeeze through, so it's honey only up there.", "thinking"]
const FRAMES_FULL := ["Every frame's drawn. You want more comb, you need another box. Sell some honey and buy one at the shop.", "shrug"]

const SHOP_OPEN := ["Supply shop. Sell some honey at the market, buy boxes and whatever else the bees need. Don't sell so much you can't feed 'em. Bees eat honey every night.", "skeptical"]
const BEAR_FENCE := ["Electric fence. Best money a beekeeper in bear country ever spends. A bear hits that wire once and thinks real hard about it.", "sly"]

const QCELL_CAPPED := ["See that crown over the hive? The queen cell's [b]capped[/b]. Open her up, find the frame with the peanut-lookin' cell hangin' off it, and split. Wait a day and they'll swarm on ya.", "pointing"]
const SWARMED := ["Dang it. Waited too long. The new queen hatched, and the old one flew off with half the foragers. That's a [b]swarm[/b]. Catch the cell sooner next time.", "exasperated"]
const SWARM_READY := ["[b]Tap a glowing stand[/b]. We'll lift the queen-cell frame, another frame of brood and a couple of honey, bees and all, into the new box. That's a [b]split[/b]. It's how beekeepers make two colonies outta one.", "teaching"]
const NO_DRONES := ["No drones? She flew out to mate and came home with nobody. She'll lay, but slow. Spell words with a [b]repeated letter[/b] to raise drones before the next split.", "confused"]
const SPLIT_DONE := ["There. New queen, her own brood, a little honey to get by. The old hive's lighter now, so build it back up. Takes a strong hive to make a split.", "pleased"]

const WIN := ["Well I'll be. You ran off a bear with a dictionary. ...I suppose you can come back tomorrow.", "laughing"]
const LOSE := ["Hmph. Bees don't quit, and neither do beekeepers. Dust yourself off and try again.", "determined"]

const HARVEST := ["Now that's capped honey. Wax caps mean it's dry enough to keep. Take what they can spare, and sell it. Never take their last frame, though. They gotta eat too.", "proud"]
const HONEY_BOUND := ["Hive's [b]honey-bound[/b]. Every cell's full of honey, so the queen's got nowhere to lay. Open her up and [b]harvest[/b] a capped frame. Look for the jar.", "exasperated"]
const BEETLES := ["See that bug over the hive? [b]Small hive beetles[/b]. Their grubs slime the honey till it runs out the door. Open up, find the frame, squash 'em.", "angry"]
const ALARM_FIRED := ["Smell that? Bananas. That's [b]alarm pheromone[/b]. One guard calls it and the whole hive comes boilin' out.", "laughing"]
const HEAT_FIRED := ["Ha! [b]Heat ball![/b] They wrap it up and shiver till it's hotter than it can stand. Cooked.", "laughing"]


# The walkthrough ends after two words; everything else comes one idea a day.
const TUT_DONE := ["Good. That's the job: spell words, grow the colony. Nothin' coming today, so take your time and find all you can.", "warm"]
# Taught at dawn on the day each idea first matters (David: one length at a time).
const DAY_TIPS := {
	2: ["Critters today. A red [b]![/b] at the edge means trouble's coming. Guards meet 'em at the door. Yesterday's new bees stand guard now, and [b]five letters[/b] makes a guard on the spot.", "determined"],
	3: ["[b]Six letters[/b] draws fresh comb, for when the frames fill up.", "teaching"],
	4: ["[b]Seven letters[/b] plants a flower. More flowers, more nectar.", "pleased"],
	5: ["Long words are rare but they pay. [b]Eight[/b] seals the hive with propolis. [b]Nine or ten[/b] sounds the alarm. [b]Eleven[/b] rolls a heat ball.", "sly"],
}
const HIVE_ROOM := ["Hive's full up. [b]Tap it twice[/b] to open it. Slide along the tabs, pull a honey frame and harvest it. Or spell six letters for fresh comb.", "pointing"]
const STARVED := ["Some of your bees starved last night. Bees eat honey, same as you eat supper. Keep enough in the hive to feed 'em all.", "sad"]
