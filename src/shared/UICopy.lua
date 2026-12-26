-- One table for the menu copy (UI personality T3, UI-PERSONALITY-SCOPE-2026-11-13
-- section 3). Voice: a friend at the garden gate, short, warm, present tense. Facts
-- (odds, prices, "looks only", "never an advantage") stay exact; buttons keep plain
-- verbs. Every line fits the width of the line it replaced on the 812 x 354 layout
-- (scripts/UICopy.spec.lua measures them).
--
-- UICopy.get("results.leave.wide") returns the string; `{name}` placeholders are
-- filled from `vars` (no concatenation at call sites, so translations slot in later).
local UICopy={}

local Table={
 -- Slice H1 (SLICE-H-PLAN): the InvalidData notice (client SaveNotice). Not an end: the server checks the save again
 -- every couple of minutes, Stars and Robux receipts are kept, and a rejoin later may load it.
 saveCheck={short="Checking your save",detail="Your save is being checked. Your Stars are safe. Try rejoining in a few minutes.",narrow="Checking save",tiny="Check"},
 care={notice={busy="Machine busy · keep carrying",dry="Find a clear dry patch",closer="Move closer to your pet or machine",changed="Your pet changed · try again",ended="Machine session ended",saving="Wait for your pet save",retry="Couldn't complete · try again"}},
 qa={coach={welcome="Merge balls. Hatch a friend.",sayHi="Say hi to {pet}"},shortfall="{count} more Stars needed",shortfallOne="{count} more Star needed",loading="Getting the preview ready…",retryPreview="Retry preview"},
 hatch={
  material={random="16 Stars · one unowned material. No duplicates.",fixed="16 Stars · one guaranteed material. No duplicates.",oddsPromise="No duplicates. Odds update with your collection.",nextPromise="No duplicates. Your next material is shown above."},
  display={charm="A charm for your pet",finish="A material for your pet",wait="A little surprise",line="The display wakes up",loading="Preparing your surprise…",material="Material for your pet",friend="New friend",firstFriend="Your first friend",owned="Already owned",refund="Already owned · {count} Stars back"},
  -- Full-screen item reveal (QA v685 H2): the rarity banner over the item's name.
  reveal={tier={Common="COMMON",Uncommon="UNCOMMON",Rare="RARE"},
   kind={toy="TOY",hue="COLOUR JAR",material="MATERIAL",feature="FEATURE",item="ITEM",finish="MATERIAL JAR",charm="CHARM",stat="STAT SNACK",name="NAME PIECE"},
   banner="{tier} {kind}",fresh="NEW {kind}",close="Close",
   -- Beta (62) row 11 ("we can rotate it ourselves?"): the hint under a reveal pet that turns by drag (HatchItemStage).
   dragSpin="Drag to spin",
   -- Beta (62) row 8: the odds chip on the Names and Snack reveal cards ({value}: the won row's chance).
   chip={Common="Common · {value}",Uncommon="Uncommon · {value}",Rare="Rare · {value}",Neutral="Chance · {value}"},
   -- QA R1 (2026-11-15): one fun line for every hatch result, shown under the name on the
   -- item reveal. 60 characters at most, in the garden's warm and quirky voice (the pets'
   -- lines are in PetCatalog). `other` covers an item that has no line of its own yet.
   describe={
    toy={ball="Round, bouncy, and never where you left it.",bone="Too good to bury. Carried everywhere instead.",
     sparkler="Fizzes like a tiny birthday. Every day is one now.",wobble_top="Spins, wobbles, never quite falls. A small miracle.",
     squeaky_carrot="Squeaks when squeezed. Does not taste like carrot.",pocket_deck="A tiny deck for tiny paws. High scores pending."},
    material={gloss="Shiny enough to check your hair in. Pets check often.",matte="Soft as chalk and twice as huggable.",
     jelly="See-through and wobbly. Do not eat, however tempting.",metal="Clinks politely. Surprisingly good at cuddles.",
     pearl_edge="A pearly shimmer, borrowed from a very kind oyster.",speckle_satin="Freckled like a robin's egg, smooth as a ribbon."},
    hue={rose="Pink as a cheek after a compliment.",tide="A jar of sea, caught on a calm day.",
     citrus="Sunshine, squeezed. Mind the pips.",iris="Dusk in a jar. Smells faintly of plums.",
     reset="Rinses a pet back to its very first colour."},
    feature={horns="Two small buds. Big plans.",claws="Tiny and fierce. Mostly used for back scratches.",
     wings="Folded neat as a letter. They flutter when excited."},
    -- Customization Egg (2026-11-16): material jars (finishJar keys) and the rare egg charms.
    finishJar={gloss="One shine closer to a mirror.",matte="A soft, chalky hush for any coat.",jelly="Wobbly, see-through, and very proud of it."},
    charm={dot="A tiny snowflake that never melts.",ring="A little ring that floats in its own orbit.",pebble="A lucky pebble, smoothed by a very old river."},
    other={toy="Something new to carry, chase and lose under things.",material="A fresh new coat. Your pet feels very fancy.",
     hue="A new colour, waiting for the right pet.",feature="Something new to grow. Give it a little time.",
     item="A little something for your garden."}}},
  footer={
   desktop="Give one a shake. The odds are on the label.",
   phone="The odds are on the label",
  },
  promise="No surprises. The odds never change.",
  -- Paid random items (LISTING.md section 7): shown under odds rounded to four significant digits.
  odds={rounded="Odds are rounded."},
  -- Customization Egg (plan 2026-11-16 §5.2, §6). Its odds move as charms are collected.
  look={charmRow="Charm · {each} each: {shapes}",charmShort="Charm · {each} each",charmName="Charms",charmOwned="Yours to keep. It floats in your pet's Secondary colour.",missing="Charms are {each} each. Still to find: {shapes}.",
   pityShort="Charm within {count} eggs",allCharmsShort="All charms found",pity="A charm within {count} eggs",pityOne="Next egg: a charm",
   pityRule="If 14 eggs pass without a charm, the next one is a charm.",allCharms="All egg charms found",
   restrictedCharm="Charm in {count} eggs",notReady="Customization Eggs are not ready yet.",
   promise={random="The odds are on the label. They shift only as you collect charms.",fixed="No surprises. Your next item is shown above."},
   openSaved={charm="Open saved charm",finish="Open saved material"},
   wear="Wear it",wearOn="Wear on {pet}",worn="Wearing it",wearRetry="Try wearing it again",later="Later",useNow="Use now",
   jar={gloss="Gloss jar",matte="Matte jar",jelly="Jelly jar"},
   reason={PoolChanged="Your odds just changed. Check them and tap again.",PolicyChanged="Your odds just changed. Check them and tap again.",
    MaxSheen="This shine is as far as it goes.",MaxJelly="This pet is as jelly as it gets.",FinishChanged="This pet's material changed. Check it and tap again.",
    Locked="Find this charm first.",NotReady="Customization Eggs are not ready yet."}},
  -- v2 hatch result card (V2-HATCH-REDESIGN-2026-11-19 2.5, R1.1): the odds tray, Hatch
  -- another, the pity tray, the skip chip and the Rare stamp.
  result={inThisEgg="IN THIS EGG",youGot="YELLOW = YOU GOT",again="Hatch another",againPrice="Hatch another  ★ {count}",
   hatching="Hatching…",more="+{count} more",tapToSkip="Tap to skip",stamp={rare="RARE!",new="NEW!"},
   need="{count} more Stars needed",soldOut="Back tomorrow",pouchFull="Pouch is full. Feed a snack first.",allToys="Every toy found",
   allFound="All collected",stockToys="{count} toys left to find",stockNest="{count} left in today's nest",
   -- Beta (62) row 8: the stock line and its note as one line on the Names and Snack reveal cards
   lineJoin="{line} · {sub}"},
  -- Restricted players (paid random items): the fixed next item instead of the odds.
  next={label="Next item",line="Next: {item}",done="All collected"},
  egg={
   toy={line="A toy to carry and chase",description="Something is rattling around in here. Hatches one toy your pet can carry and play with.",per="1 toy per egg"},
   -- Beta 54 note 5 (switch toy_daily): the daily Toy Egg's pane.
   toyDaily={description="Hatches one of today's toys in its colour. A colour of a toy you don't have brings the toy too. Tap a pick to see it."},
   material={line="A fresh new coat",description="Smooth and heavy. Hatches one material that changes how your pet's body catches the light.",per="1 material per egg"},
   hue={line="A jar of colour",description="Hatches one pigment jar to change your pet's colour.",per="1 jar per egg"},
   look={name="Customization Egg",line="Colours, materials and the odd charm",description="Hatches one jar of colour or material. Now and then, a rare charm.",per="1 item per egg"},
   feature={line="Horns, claws or wings",description="Something pointy is growing in here. Hatches one feature item to grow on any pet.",per="1 item per egg"},
   stat={name="Stat Egg",line="A snack that speeds up training",description="Hatches one Stat Snack. Feed it to your pet: the next XP it earns in that stat counts extra.",per="1 snack per egg"},
   -- The daily rack (ROTATION-BRIEF 3, switch daily_rack): today's outfit picks.
   outfit={name="Outfit Egg",line="Today's picks: hats, tees and more",description="Hatches one of today's outfit picks for your pet. Tap a pick to see it on.",per="1 outfit per egg"},
   -- Rotation slice 2 (ROTATION-2-BRIEF 1 and 2, switches rack_toys / rack_deck): the Toy Colour Egg and the Deck Egg.
   toycolour={name="Toy Colour Egg",line="New colours every day",description="Hatches a new colour for a toy you own. Tap a pick to see it.",per="1 colour per egg"},
   deck={name="Deck Egg",line="New picks every day",description="Hatches one of today's plates or ball themes for your Pocket Deck. Tap a pick to see it.",per="1 deck pick per egg"},
   -- The Pal Egg (artifacts/pals-2026-12-26/PLAN.md): one new pal per egg.
   pal={name="Pal Egg",line="A new pal for your garden",description="Someone is wriggling in here.",per="1 new pal per egg"},
  },
  -- v2 Stat Eggs (V2-SCOPE 5, V2-PET-AND-SNACKS 2): the odds card, the button and the reveal.
  stat={
   each="Each stat",eachLabel="One of {count} stats, {each} each: {names}",
   size={nibble="Nibble · 2x 50 XP",snack="Snack · 2x 120 XP",feast="Feast · 3x 120 XP"},
   pity="A Feast within {count} eggs",pityOne="Next egg: a Feast",pityRule="If 7 eggs pass without a Feast, the 8th is a Feast.",
   next="Next: {stat} {size}",cycle="Sizes follow a ten-egg cycle: 6 Nibble, 3 Snack, 1 Feast.",
   promise={random="The odds are on the label. A Feast within 8 eggs.",fixed="No surprises. Your next snack is shown above."},
   hatch="★ Hatch {count}",free="Open free egg ({count})",soldOut="Back tomorrow",pouchFull="Pouch full · feed a snack",
   allMaxed="Every stat is at 99",notReady="Stat Eggs are not ready yet.",noPet="Hatch a pet first",
   today="{count} of {total} left in today's nest",freeLine="{count} free eggs to open",
   reveal={kind="STAT SNACK",name="{stat} {size}",boost="{mult}x for your next {count} XP",feed="Feed now",keep="Keep",kept="In your pouch"},
   reason={PoolChanged="Your odds just changed. Check them and tap again.",PouchFull="Your pouch is full. Feed a snack first.",SoldOut="Today's nest is empty. Back tomorrow.",
    NeedStars="You need more Stars.",NoFreeEgg="No free egg to open.",AllMaxed="Every stat is at 99.",PetNotOut="Bring your pet out first.",ClockRollback="One moment, then try again.",
    ExpiredDay="A new day just started. Tap again.",Busy="Finishing your last save…",Throttled="One moment…",Retrying="Still saving… your egg will show here.",Timeout="Still saving… your egg will show here.",Disabled="Stat Eggs are not ready yet."},
  },
 },
 style={
  promise={
   faceplates="Fixed prices. No random plates.",
   backgrounds="Backgrounds are earned, not bought.",
   balls="Just for looks. Never an advantage.",
  },
  balls={pitch="Same sizes, same rules. Only cuter."},
  -- Levels matter S3: the Effects tab (deck juice).
  effects={title="Effects",pop="Merge pop",trail="Drop trail",start="Start",classic="Classic",promise="Just for looks. Never an advantage.",locked="Needs {name} {level}"},
 },
 -- Beta 34 QA (Spencer): the Pocket Deck round HUD in words. `goal`: each field goal as a plain instruction, longest
 -- line first (GoalWords; {ball} is "a green ●" on the deck, "a green ball" in plain text). `chain`: what the chain
 -- does (each merge within 1.25 s of the last adds 10 points to it, BoardConfig.mergeScore). `quests`: the deck's
 -- button that opens the quest log.
 deck={
  goal={make="Make {ball} {where}",makeUp="Make {ball} or bigger {where}",match="Match two {small} {where}",
   merges="Make {count} merges {where}",chain="Make {count} quick merges in a row",
   -- 2026-12-02 "Aim pays": a merge goal that wants more than one (Medium's centre goals: "Make 2 yellow balls in the middle")
   makeMany="Make {count} {balls} {where}",
   short={make="{ball} {where}",makeMany="{count} {balls} {where}",match="Two {small} {where}",merges="{count} merges {where}",chain="{count} quick merges"},
   tiny={make="{ball} {where}",makeMany="{count} {ball} {where}",merges="{count} merges",chain="{count} in a row"},
   where={left="on the left",right="on the right",center="in the middle",any="anywhere"},
   whereTiny={left="left",right="right",center="middle",any="anywhere"},
   next="Next, {goal}",done="Done!",
   -- beta 44 note 7: beside the drawn target ball (GoalWords.ball), no colour word
   ball={make="Make one, {where}",makeUp="Make one or bigger, {where}",match="Match two, {where}",makeMany="Make {count}, {where}"}},
  -- 2026-12-02 "Aim pays": the dropped ball merged with its match on first contact (AeroJuice:directHit)
  direct={hit="Direct hit!",streak="Direct hit x{count}!"},
  -- Deck v2 Daily (DeckDaily; Fable DECK-V2-DESIGN C): today's shared round and its boards
  daily={name="Daily",button="★ Daily: {title}",buttonShort="★ Daily",chosen="★ Daily (on)",locked="Daily in {count} rounds",boardButton="Today's board",
   boardTitle="Today's board",boardSub="{title} · new Daily in {left}",here="HERE",top="TOP TODAY",friends="FRIENDS",empty="No scores yet. Win the Daily to post one!",
   today="Today: {best}",place="{place} here",
   -- phone results (Fable PHONE-READABILITY A3): the Star pane's foot chip, and the first finish's own payout row
   chipLine="{best} · {place}",chip="Today's board ›",firstRow="Daily first finish",
   -- Weekly Daily egg (Fable WEEKLY-DAILY-EGG, "Revised 12-03"): 5 Dailies in a quest week bank a free Paint Egg. Words to
   -- keep: "Daily" (never "challenge"), "Free egg" (never "reward" or "prize"), "days" (never "streak").
   egg={tile="Free egg: {count}/5",tileDone="Free egg earned ✓",tileFull="Hatch your free eggs!",progress="Free egg: {count} of 5 days",
    earned="5 Dailies! Free egg ready!",go="Hatch it",from="For 5 Dailies this week!",more="{count} free eggs waiting",
    row="A free egg for your Dailies",help="Finish the Daily on 5 days in a week for a free colour egg. Win or miss, it counts.",
    wait="Your free egg waits for new colours.",saved="Your free egg is saved for later."}},
  -- Deck v2 learn moments (Fable DECK-V2-LEARN, FeatureFlags.DeckLearn): each shown once. The star names are the
  -- deck.stars words; "Daily" stays "Daily". Max lengths: stars 18, aim.card 26, aim.go 16, aim.miss 38, daily.open 24,
  -- daily.sticker 5, daily.line 56, jackpot.two 14.
  learn={stars={goals="Goals: all done",tidy="Tidy: a low pile",sharp="Sharp: a big score",sharpHard="Sharp: a JACKPOT",all="All 3 pay {amount} ★"},
   aim={card="New: goals have a spot!",go="Aim your drops!",miss="Goals have a spot now. Aim for it!"},
   daily={open="New: the Daily is open!",sticker="NEW!",line="One board for everyone today. Your best try counts!"},
   jackpot={two="Two = JACKPOT!"}},
  -- Deck v2 tension (Fable DECK-V2-DESIGN D): a save under the line, the round's first V, two Vs merging
  tension={phew="Phew!",bigOne="Big one!",jackpot="JACKPOT!",another="Make another!",anotherShort="One more!"},
  -- Deck v2 personal bests (DeckBests; Fable DECK-V2-DESIGN B): per layout and difficulty
  best={headline="NEW BEST!",beat="Best {old} → {new}",stars="New best: {stars}",first="Best saved: {score}",toBeat="Best to beat: {score}",
   chip="BEST {score}",chipNew="NEW BEST",none="No best yet"},
  -- Deck v2 stars (DeckStars; Fable DECK-V2-DESIGN A): the three stamps, the rated headlines, the missed-stamp hint
  stars={goals="Goals",tidy="Tidy",sharp="Sharp",sharpRow="Sharp",pickerTop="Perfect round pays {amount}",
   headline={one="ROUND WON!",two="GREAT ROUND!",three="PERFECT ROUND!"},
   -- a phone's narrow Star pane (Fable PHONE-READABILITY A2): when the long one would shrink under 0.8
   headlineShort={one="YOU WON!",two="GREAT!",three="PERFECT!"},
   -- short: they sit in the payout card's last line
   hint={tidy="Tidy: end under the gold line",sharpScore="Sharp: {score} pts (you got {got})",
    sharpEither="Sharp: {score} pts or two V's",
    sharpBoth="Sharp: two V's and {score} pts"}},
  chain={line="Quick merges in a row score more",short="Quick merges score more",tiny="Be quick: more points",
   toast="Chain ×{count}! Quick merges in a row score more"},
  quests={open="Open",button="Quests"},
  -- Deck juice P2 (AERO-JUICE-BRIEF 2, AeroJuice): the one praise word over the well on a chain of 5 and up (5, 6, 7,
  -- 8 and up). Original words; never a clock, a near miss or an upsell.
  praise={bubbly="Bubbly!",fizzy="Fizzy!",sparkly="Sparkly!",sky="Sky high!"},
  -- DECK-FEEL-BRIEF 6 (Alive deckfeel): the hint row while the Difficulty card is the control (▲▼ on keys and pads).
  level={hint="Level"},
  -- Fable PHONE-READABILITY B: the phone picker's goal line
  pickerGoal="Goal: {goal}",
  -- DECK-FEEL-BRIEF 8: the so-close line names what was reached, never what was lost; the new best's stamp.
  feel={toGo={one="1 goal to go",many="{count} goals to go"},best="New best!"},
 },
 results={
  -- phone payout rows (Fable PHONE-READABILITY A1): one line each in a 108-125 pt pane
  short={win="Win",tidy="Tidy",sharp="Sharp",double="2× Stars",supporter="Supporter",dailyFirst="Daily 1st",effort="Effort",goalMet="Goal met",welcome="Welcome"},
  inPlace={noStars="No Stars this round",total="Total  ★ {count}",metrics="Score {score} · Best {best} · Chain ×{chain}",replay="Replay",hatch="Hatch eggs"},
  leave={
   wide="Back to the garden",
   mid="Leave to garden",
   narrow="Leave",
  },
  saved={done="Tucked into your wallet",pending="Saving…"},
  -- Growth cuts (2026-11-25): the Welcome bonus payout row and the next-egg nudge under the Star.
  starter={row="Welcome bonus"},
  next={ready="{egg}: you have enough!",short="{egg}: {count} more Stars",shortOne="{egg}: 1 more Star",free="{egg}: this one is free!"},
  -- QA Q5: the come-back strip's left cell (Stars earned from rounds today, no cap).
  today={label="TODAY",line="★ {count} earned",short="Today: ★ {count}"},
  nudge={
   up="Brave? {heat} pays {low} to {high}",
   again="A win on {heat} pays {low} to {high}",
  },
 },
 shop={
  short={
   one="1 Star short. One more round?",
   many="{count} Stars short. One more round?",
   plain="{count} Stars short",
   plainOne="1 Star short",
  },
  reason={
   needStars="Not enough Stars",busy="Busy, try again",throttled="Try again in a moment",priceChanged="Price changed",
   unowned="Not owned yet",notOwned="Buy it first",retrying="Still saving…",
   needsLevel="Your pet needs a higher level first",
  },
  -- Levels matter S2: the chip on a locked item, and the way to train for it.
  needs={stat="Needs {name} {level}",total="Needs total level {count}"},train="Train {name}",
  failed={bought="Not bought",applied="Not applied",saved="Not saved"},
  -- QA Q2.4: an optimistic change the server refused, now put back.
  rolledBack="Didn't save, so it's back how it was",
 },
 items={note={empty="You have no items",full="Belt's full. Use one first."}},
 menu={subtitle={locked="Win a round and this opens up",empty="Round not started",paused="Round paused"}},
 -- QA Q5 machine hub: the Pocket menu outside rounds, one tile per machine.
 hub={quests={title="Quests"},
  title="Pocket menu",eyebrow="Garden",
  promise="Every machine, one tap away.",
  tile={
   hatch={name="Hatch eggs",line="Eggs, odds and today's stamp"},
   style={name="Deck style",line="Faceplates, backgrounds and balls",short="Style"},
   companions={name="Companions",line="Pets, wardrobe and customize"},
   quests={name="Quests",line="Daily and weekly quests"},
   book={short="Book"},
   settings={name="Settings",line="Sound, music and motion"},
  },
  status={stamp="STAMP READY",locked="LOCKED"},
  -- QA 2026-11-14 U2: progress chips on the hub tiles and the "this week" shelf sticker.
  chip={quests="{done}/{total} today",stamp="Stamp {count}/{total}",book="{percent}% found",toys="{owned}/{total} toys",
   styles="{owned}/{total} styles",outfits="{owned}/{total} outfits"},
  week="This week",
 },
 pause={settings="Settings"},
 -- Empty states (T12, wired by P3 with the pet peek).
 -- `solo` lines are the no-pet versions (fresh save).
 quests={allDone="All done. {pet} is impressed.",allDoneSolo="All done for today."},
 wardrobe={empty="Nothing to wear yet. {pet} doesn't mind.",emptySolo="Nothing to wear yet.",emptySlot="Nothing for this slot yet."},
 companions={wearing={none="Nothing yet"},toys={name="Toys",line="Something to carry and chase"}},
 -- QA Q2.7: petting pays +1 Star, five times a day.
 -- G2 (FirstHelloBonus): the first paid pet on a new save, gold over the pet; {count} is the receipt's total.
 pet={star="+1 ★",hello="First hello! +{count} ★",capped="{pet}'s had plenty of pets today",cappedSolo="Plenty of pets today",
  -- The petting screen (ONBOARDING-V3-BRIEF section 4, switch pet2): the bottom hint, the favourite spot's line, Back's label.
  -- Retention slice 3 (SLICE3-BRIEF R3, Onboard `petfirst`): the first visit's hint before the touch, after its burst,
  -- and the small pill while the first award saves.
  cuddle={rub="Rub {pet}!",loves="{pet} loves this!",back="Back",friend="your pet",touch="Touch {pet}!",more="Keep rubbing!",saving="Saving…"},
  -- Beta (42) D13: the pet screen's name pill for a pet with no name yet.
  unnamed="Pet"},
 -- Play-forever F2: collection book, stamp card, restricted eggs.
 book={
  title="Collection book",eyebrow="Garden",
  entry={line="Pages to fill, Stars to find",claimOne="1 TO CLAIM",claimMany="{count} TO CLAIM"},
  records={name="Records",line="Your lifetime numbers",empty="Play a round and your records start here."},
  promise="Every page pays once. Nothing to buy.",
  claim="Claim ★{reward}",claimShort="★{reward}",claimed="Claimed",pending="Saving…",retrying="Still saving…",
  timeout="Still saving. Try again soon.",failed="Not claimed",
  owned="{owned}/{total}",
  found="Found",missing="Not yet",empty="Nothing on this page yet.",
  bookworm={line="Finish any three pages: Bookworm faceplate",short="3 full pages: Bookworm",done="Bookworm faceplate is yours",count="{count}/3"},
  toast={claimed="Page milestone",bookworm="Bookworm faceplate unlocked",plate="{name} faceplate unlocked"},
  hint={pages="Pages",move="Move",claim="Claim",back="Back"},
  -- Levels matter S1: "where to find" on empty spots (Smarts 5).
  where={balls="In Deck style, under Balls.",faceplates="In Deck style, under Faceplates.",wardrobe="In Companions, under Wardrobe.",
   toy="Hatches from the Toy Egg.",finishJar="Hatches from the Customization Egg.",charmEgg="Hatches from the Customization Egg.",charmEarned="Earned by playing. Check its page.",
   pets="Say hello in Companions.",discoveries="Play a round and it will turn up."},
  stats={rounds="Rounds played",winsEasy="Wins on Easy",winsMedium="Wins on Medium",winsHard="Wins on Hard",tidyWins="Tidy wins",
   merges="Merges",bestChain="Best chain",tierFive="Tier V balls",itemsUsed="Items used",pets="Pets hatched",
   starsEarned="Stars earned",starsSpent="Stars spent",stamps="Stamps collected"},
 },
 -- Pet Park K3: the park chip (shown only while the owner is inside the kerb).
 -- Garden Dash (V3 slice S7). Short: most of it is read while running.
 dash={title="Garden Dash",prompt="Race",fun="Just for Fun",stats="Stats On",trial="Time Trial",jump="Jump",dash="Dash",stones="Take the stones",
  go="GO!",perfect="Perfect!",clear="Nice!",trip="Oops!",clover="Lucky clover!",zoom="Zoomies!",puff="Phew!",leave="Leave race",again="Race again",done="Done",
  hint={jump="Tap Jump now!",dash="Hold Dash!"},
  newCup="You won a cup!",gather="{name} · {count} of 8 · {left}",queue="You're in line. Tap to leave.",
  -- Beta 14 F2 (WORLD-AND-NEST-LOOK 5): leaving the line, by its rail line, the gate's prompt or the rope ring.
  line={title="Leave the line?",line="You'll lose your spot for the next race.",yes="Leave",no="Stay in line",left="You left the line.",prompt="Leave line"},
  gate={line="Your pet runs. Jump the hoops. Hold Dash to zoom!",modes="Just for Fun: all pets equal. Stats On: your pet's levels count."},
  ask={title="Leave the race?",line="Your pet runs on, but you won't get a ribbon.",yes="Leave",no="Keep racing"},
  ordinal={p1="1st",p2="2nd",p3="3rd",p4="4th",p5="5th",p6="6th",p7="7th",p8="8th"},
  medal={bronze="Bronze cup time!",silver="Silver cup time!",gold="Gold cup time!"},
  result={place="You finished {place}!",trial="{time} s!",noTime="Almost home!",time="Time {time} s",home="Almost home!",tryAgain="Try again for a cup!",best="Best {best} s",
   stars="+{reward} Stars ({done} of {total} today)"},
  reason={Far="Come closer to the gate",NoPet="Bring your pet with you",NoCharacter="Try again in a moment",Carried="Put your pet down first",Busy="Your pet is busy",
   Petting="Your pet is busy",Hatching="Finish hatching first",Saving="Saving. Try again soon",Queued="You're in line for the next race!",WrongBand="That race is for other levels. You're next!",
   Full="The line is full",Off="The race has stopped",Error="The race has stopped",Empty="The race has stopped",Deck="You left the race",Left="You left the race",
   PetChanged="You changed pets",AlreadySeated="You're already in",Throttled="One moment",StalePet="Try again in a moment",other="Can't race right now",
   -- The Play Den (PLAY-DEN-BUILD-PLAN): the meadow's hop found no race gathering; the den closed while you waited there.
   Missed="That race has started",Closed="The Play Den closed"},
  -- The Play Den: the meadow pad's prompt while the den is open (it only hops into a race that is gathering).
  join="Join race",
  -- Beta 44 note 22: the server's messages in chat, to everyone. {player} is a Roblox display name, {pet} a pet's name.
  -- Beta (60) note 1: soon says where, never when (no countdown or hurry words). Beta (61) note 1: soon is the queue
  -- opening (a gathering, an invitation), won the race's end.
  say={soon="🏁 A Garden Dash is gathering at the gate — come race!",won="🏆 {player}'s {pet} won the Garden Dash!",
   wonPet="🏆 {player}'s pet won the Garden Dash!"}},
 -- Server-wide rare hatch (2026-11-30; Spencer: "server wide rare hatch notifications"): one chat line to everyone when
 -- a player hatches an Epic or Sparkle item (or a Names Egg Rare). {player} is a Roblox display name, {item} one of the
 -- item phrases below, {chance} the exact chance the egg showed ("1%", "0.4%", "2.152%"). HatchAnnounce.
 rareHatch={say={rare="✨ {player} hatched a RARE {item}! ({chance})",epic="✨ {player} hatched an EPIC {item}! ({chance})",
   sparkle="✨ {player} hatched a SPARKLE {item}! ({chance})"},
  -- {name} is the item's catalogue name ("Pebble", "Mint Pom Beanie", "Thunderbun").
  item={outfit="{name}",toy="{name}",item="{name}",plate="{name} faceplate",ball="{name} balls",colour="{name} paint",
   mat="{name} finish",charm="{name} Charm",name="“{name}” name"}},
 -- The Play Den (PLAY-DEN-BUILD-PLAN, step A): the sign over the cave mouth and the prompts' object names.
 den={name="The Play Den",board="Notice board",table="Pocket Deck"},
 -- Things to do (V3-THINGS-TO-DO-PLAN-2026-11-22): the Pocket menu tile, its page and the trail's marker.
 -- Beta 44 (ONBOARD-SIMPLIFY-BRIEF 4): `open` and the learn rows (customize, dress, quests, book, style).
 things={title="Things to do",new="New",play="Play",show="Show me",open="Open",tile={line="Every game in the garden",short="Things"},
  customize={name="Customize your pet",line="Colours and materials"},dress={name="Dress up your pet",line="Try on outfits"},
  -- beta 46 note 13: the stats learn row (Show me rings the pet screen's Stats)
  stats={name="See your pet's stats",line="Heart, speed and more"},
  quests={name="Finish quests",line="{done}/{total} today"},book={name="Fill your collection book",line="{percent}% found"},
  style={name="Change your deck style",line="{owned}/{total} styles"},
  deck={name="Pocket Deck",line="Play a round"},
  den={name="The Play Den",line="Games inside the cave"},
  dash={gather="Race: {count} of 8",live="A race is on",idle="Start a race",prizes="Stars races today: {done} of {total}"},
  finds={name="Garden finds",waiting="{count} finds waiting",one="1 find waiting",later="Come back later",done="All found today"},
  -- FABLE-BRIEFS-2 1.3 (Fable's line, cap 38) while the wishing star is on; the row's `name` is Opus's, for Fable's review.
  wish={name="Wishing star",line="Watch for the wishing star at night"}},
 -- Garden finds (V3-FINDS-BUILD-PLAN-2026-11-22): the trail's marker and the Smarts a find paid.
 finds={name="Garden find",gain="+{count} Smarts"},
 -- Onboarding v3 (ONBOARDING-V3-PLAN-2026-11-23 section 6): the need bubbles (Things to do top row), the station label
 -- tips, the Sleepy Nest, the See you tomorrow strip, the welcome-week card and the veterans' ticket. Whole sentences.
 onb3={
  -- Beta (12) QA O1 (Fable, GARDEN-LIFE-NEST-LOOK.md section 5): the egg naps, you come back, you hatch a gift. Never
  -- "ready", "growing" or "sleepy" for the same thing. {hours} is Nest.Hours, never typed.
  need={hi="Say hi to {pet}.",toy="{pet} wants a toy.",deck="{pet} wants to watch you play.",nest="Tuck in {pet}'s egg.",
   park="{pet} wants to meet friends.",egg="{pet}'s egg is ready to hatch!"},
  tip={hatch="{pet} found the egg machine!",style="Dress up your Pocket Deck here.",companions="Care for {pet} here.",
   park="Pets play together in here.",nest="{pet}'s Bonus Egg is napping. Hatch it later for a free gift."},
  nest={title="Bonus Egg",sign="{pet}'s egg",signPlain="Your egg",how="{pet}'s egg naps for {hours} hours. Come back to hatch a gift.",
   howPlain="This egg naps for {hours} hours. Come back to hatch a gift.",
   inside="Inside: {item} and {stars} Stars.",insideStars="Inside: {stars} Stars.",
   -- The gift chain (Onboard "gifts", GIFT-ART-BRIEF 4): the gift's name waits for the hatch; the Peek's pill.
   insideKind="Inside: {kind} and {stars} Stars.",kind={hat="a hat",neck="a neck piece",toy="a toy",charm="a charm"},sweet="Sweet dreams!",
   hours="Hatches in {hours} h",tomorrow="Hatches tomorrow",minutes="Hatches in {minutes} min",ready="Hatch me!",tuck="Tuck in",hatch="Hatch",
   tuckedFirst="Tucked in! Come back in {hours} hours to hatch a gift.",
   tucked="Sleep tight. It naps while you're away.",
   -- Beta (62) row 7: a tucked egg's prompt and its tap's one line ({clock} is "Hatches in 8 h" / "Hatches in 20 min").
   tuckedVerb="Tucked in",tuckedNow="Tucked in! {clock}",next="A new egg is napping. Come back in {hours} hours.",count="Egg {count} of 7",
   chipHours="{hours} h",chipMinutes="{minutes} min",chipReady="Hatch egg!",got="{item} from the Bonus Egg!",
   pinReady="Hatch!", -- beta 14 Q1: the Show me pin over a ready egg
   -- The egg corner (EGG-CORNER-LOOK 3): Peek (the nest prompt while it naps), the "?" disc's label, and the "?" card.
   peek="Peek",helpAsk="What is this?",
   help={title="Bonus Egg",what="A free bonus egg, asleep in the nest. It's not one of the eggs at the machine.",time="It naps for {hours} hours, even when you're not playing.",
    gift="When it wakes up, come back and hatch it for a gift.",free="It's always free. You never need Stars for it.",
    next="Hatch it, and a new egg starts its nap.",wait="Naps can't be hurried. Go play, it will be here.",button="Got it"}},
  -- QA-R2-LOOK 5 (Spencer R2.6): "Coming up", a live status of what is on its way. Whole, short and tiny forms; the
  -- bare numbers ("+25", "2") are never sent for translation. {hours} and {minutes} are the egg's or the day's clock.
  strip={title="Coming up",wait="Miss a day, lose nothing.",
   eggHM="Egg in {hours} h {minutes} m",eggH="Egg in {hours} h",eggM="Egg in {minutes} min",eggSoon="Egg in under 1 min",eggReady="Egg ready!",
   stampReady="Stamp {count} ready: +{stars}",stampNext="Next stamp: +{stars}",stampIn="Stamp {count} in {hours} h",
   stampInHM="Stamp {count} in {hours} h {minutes} m",stampInM="Stamp {count} in {minutes} min",
   questsLeft="{left} quests to go",questsOne="1 quest to go",questsDone="Quests done!",questsIn="New quests in {hours} h",
   questsInHM="New quests in {hours} h {minutes} m",questsInM="New quests in {minutes} min",questsReady="{count} ready to claim",
   short={hm="{hours} h {minutes} m",h="{hours} h",m="{minutes} min",soon="<1 min",ready="Ready!",left="{left} left",done="Done!"},
   tiny={hm="{hours}h {minutes}m",h="{hours}h",m="{minutes}m",soon="<1m",ready="Ready!",done="Done"},
   go={nest="Go to the nest",stamp="Open the stamp card",quests="Open quests"}},
  week={title="Welcome week done!",line="{pet} loves the garden. A new egg naps in the nest after every hatch."},
  new={title="New in the garden",line="{pet} has a nest now."},
  charm={name="Nest Charm"},
  notify="{pet}'s egg is ready to hatch!",notifyPlain="Your egg is ready to hatch!",
 },
 park={waitIdle="Pets are playing",count="Pets playing {count}/{capacity}",full="Park full · {count}/{capacity}",otherHasRoom="The other park has room",games="Games {count}/{target}",playing="Playing · {count}/{target}",saving="Saving · {count}/{target}",name="Pet Park",playDate="Play date {count}/{target}",done="+{reward} ★ today",
  -- Beta (17) U1 (CAPSULE-AND-HUD-LOOK 2): the rail's play date ticket, with the Things page's name. 3 is the day's
  -- target, not a limit. The phone line (a top bar under 600 px) is park.playDate.
  date={games="Play date {count}/{target} · +{reward} ★",playing="Play date {count}/{target} · playing",
   saving="Play date {count}/{target} · saving",done="Play date done · +{reward} ★"},
  throw="Throw",ballOut="Ball is out",fetching="They’re on it.",fetchWait="Give them a moment.",fetchUnavailable="The ball needs a clear lane."},
 -- Remaining Welcome board and optional first-spend route. Catalogs own prices/odds.
 onboarding={
  welcome={friend="Hatch a friend",match="Merge",more="One more!",skip="Skip tutorial",saving="Saving…",static="↓",gamepad="D-pad · A",keyboard="← → · SPACE",egg="Mystery egg"},
  crack={tap="Tap the egg!",click="Click the egg!",pad="Press A!"}, -- the First Hatch (Onboard "crack"), by last input
  spend={hatch="Hatch eggs",give="Give to {pet}",store="Store",ready="A toy for {pet}",line="Choose a Toy Egg when you're ready."},
 },
 -- Onboarding v2 (artifacts/qa-2026-11-26-beta35/ONBOARDING-V2.md): one instruction a step, 16 characters or fewer,
 -- never a key name (a phone shows a hand, a computer the words, a gamepad the button picture).
 onb2={
  deck={drop="Drop a ball!",match="Match two!",two="2 more!",one="1 more!",hatching="It's hatching!",click="Click to drop",
   -- Onboarding v3 section 5 (Onboard "deck2"): the punch word over the well on combos 1 and 2 (combo 3 says
   -- `hatching`), and the big sun-gold numeral over "2 more!" / "1 more!".
   nice="Nice!",close="So close!",numTwo="2",numOne="1",
   -- The onboarding fun pass (deck2): the egg's own words after combos 1 and 2, in place of `two` / `one`.
   moved="It moved!",cracking="It's cracking!"},
  stork={delivery="A delivery!",skip="Skip"},
  crack={tap="Tap the egg!",click="Click the egg!",pad="Crack it!"},
  card={meet="Meet {pet}"},
  guide={pet="Pet {pet}!",nest="Tuck the egg in!",deck="Play for Stars!",allSet="You're all set!",deckIcon="Deck",ballIcon="Ball",eggsIcon="Eggs"},
  replay="Watch the first hatch again",
 },
 -- Onboarding v3 brief section 1 (Onboard "lead", qa-2026-11-27-beta37/ONBOARDING-V3-BRIEF.md): two lines, a headline
 -- of 16 characters or fewer and a sub-line of 28 or fewer; the post-tuck toast. The onboarding fun pass: the headlines
 -- are the pet's own voice (it asks, we do not order); thisWay is the nudge's word over "This way!". Beta (40): the
 -- tuck's sub-line and the toast count down to the hatch ({hours} / {minutes}: PetLead.hatchWords), never "tomorrow".
 onbLead={pet="Pet me!",follow="This way!",followSub="A new egg is waiting",tuck="Tuck it in!",tuckSub="It hatches in {hours} h",
  tuckSubMin="It hatches in {minutes} min",
  deck="Let's win Stars!",deckSub="Stars turn the crank!",thisWay="Come on!",toast="Sweet dreams! It hatches in {hours} h.",
  toastMin="Sweet dreams! It hatches in {minutes} min."},
 -- The gift chain (ONBOARDING-FUN-PASS section 2, Onboard "gifts"): the pet asks (its own voice), a headline of 16
 -- characters or fewer and a sub-line of 28 or fewer; the gift card, the Things row and the parked lines.
 onbGift={
  -- Beta 42 note 2: the sub-line says where to go ("it says free egg above the bear, but not go to the egg machine").
  paint="A gift for you!",paintSub="Free egg at the machine!",toy="A toy for me?",toySub="Toy Egg at the machine!",
  snack="A snack for me?",snackSub="Snack Egg at the machine!",pull="Egg time!",pullSub="You have enough Stars",
  park="Let's go play!",parkSub="The Pet Park is open",dash="Race time!",dashSub="Try the Garden Dash",
  nest="It's hatching!",nestSub="Come and see",waiting="Gift waiting!",waitingSub="At the egg machine",
  -- Onboarding part 2 (ONBOARDING-P2-BRIEF 1): at the machine the bubble says tap it (the shop opens on the free egg);
  -- "Turn it!" is gone with the chip. freeEgg is the machine's prompt too while a gift waits.
  -- Beta (50) notes 1 and 3: the pull and the machine step say what to do and where ("You can hatch one!" and "Tap
  -- the machine!" were not specific enough).
  -- Retention slice 3 (SLICE3-BRIEF R4, Onboard `gifthere`): the first gift opens where the player stands; "Egg time!"
  -- (pull, above) at the machine.
  hereSub="Tap to open it!",pullHere="Pick an egg!",pullHereSub="Stars turn the crank",
  atMachine="Open the egg machine!",atMachineSub="Your free egg is inside",nudge="For you!",throw="Throw it!",
  -- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 2, FABLE-CALLS.md Job 1): `gifthere` off, the Bear leads
  -- the first gift to the machine; the bubble rides over it (the pet invites, never a button; paint stays the Paint gift's)
  lead="Come with me!",leadSub="A gift at the egg machine!",leadNudge="Over here!",
  fetch="{pet} learned Fetch!",fetchSub="Throw the ball any time",
  freeEgg="Free egg!",wipe="{pet} is {colour}!",
  -- Spencer 2026-12-03: "it should say a gift from your pet"
  card={title="A gift for you!",from="A gift from your pet!",paint="Paint {pet}!",play="Play!",later="Later",keep="Keep it",
   pot="{name} paint pot",potOdds="Each colour: 1 in 4",toyOdds="Each toy you don't have: 1 in {count}",deeper="Deeper {name}!",
   free="Free",snack="A snack for the racer!"},
  row={name="Gift waiting",line="A free egg at the egg machine",lineSnack="A free Snack Egg at the machine"},
  -- The Hatch eggs screen in gift mode (ONBOARDING-P2-BRIEF 1, step 4): the tile's sticker, the pane's price, its button
  -- and its promise line.
  shop={free="FREE",price="Free",hatch="Hatch free!",from="A gift from your pet!"},
  busy="Try again in a moment.",room="Make room in the pouch first.",bring="Bring {pet} out first.",
 },
 -- The daily rack (qa-2026-11-28-rotation/ROTATION-BRIEF 3 and 4, switch daily_rack): the Outfit Egg's pane, the
 -- Today's picks sheet, its answers, its reveal and the onboarding gift. Kid safety: never a countdown, a clock, "last
 -- chance" or "only today"; the day changes ("New picks every day") and everything comes back ("They come back").
 rack={label="Today's picks",line="New picks every day",title="Today's picks",back="Missed one? They come back.",
  -- beta 54: "Your gift" was `gift`, shadowed by the `gift` table below (the pill showed its key); now yourGift
  yourGift="Your gift",yours="Yours",next="Next",hatch="★ Hatch {count}",notReady="Not ready",full="Closet full",
  rest="You have today's picks! New picks tomorrow.",restButton="New picks tomorrow",gotIt="Got it",close="Close",
  -- Beta (62) row 6 (Spencer: "should be headed ... today's customizations"): colours, materials and charms
  paintTitle="Today's customizations",paintLine="Every colour comes back",paintDaily="One colour splashes extra each day",
  paintBack="Every colour comes back.",splash="Today's splash",
  rarity={common="Common",uncommon="Uncommon",rare="Rare",epic="Epic",legendary="Sparkle"},
  sticker={common="Common!",uncommon="Uncommon!",rare="Rare!",epic="Epic!",legendary="Sparkle!"},
  answer={done="All picked for today — new picks tomorrow",changed="Today's picks changed. Take a look!",day="New picks are here!",
   full="Your closet is full",busy="Try again in a moment.",reveal="Open your last egg first.",oops="That didn't work. Try again."},
  reveal={detail="{rarity} · {percent}",description="Yours to keep. Wear it any time in the Wardrobe.",wear="Wear it!",later="Later",
   worn="{item} on!"},
  gift={per="A gift: 100%",note="New picks every day!",cute="So cute!",description="It's on! More picks come from the Outfit Egg.",
   -- beta 54 note 6: the notice on top of the picks while onboarding (the gift's hat is 100%; the rest come later)
   later="Your gift is free! The other picks unlock after the tutorial.",laterAll="These unlock after the tutorial."},
  teach={odds="Tap to see today's picks!"},
  -- lane C's closet (Wardrobe under daily_rack): its link to the Outfit Egg and its words
  closet={fromEgg="From the Outfit Egg",go="Hatch one",tile="Outfit Egg",more="More colours in the egg",
   promise="New picks every day",reason="This comes from the Outfit Egg",
   -- the Book's Wardrobe page and the Companions hub line under daily_rack (their readers pick it while the rack is on)
   book="Hats and bits to wear, from the Outfit Egg. Looks only.",hub="Hats, shirts and more from the Outfit Egg"},
  look={noPity="Every egg has a chance at a charm.",noPityShort="Charms: a chance every egg"},
  -- Rotation slice 2 (ROTATION-2-BRIEF 5; lanes A, C, D, E): the Toy Colour Egg, the Deck Egg and Angel Wings. Never a
  -- clock: "New colours every day", "They come back".
  toy={title="Toy Colour Egg",label="Today's toy colours",line="New colours every day",locked="Get this toy from the Toy Egg",
   lockedTag="Get toy",rest="You have today's colours! New colours tomorrow.",restButton="New colours tomorrow",
   more="More colours in the Toy Egg",original="Original",use="Use it!",worn="{item} in use!",
   description="Yours to keep. Change toy colours any time in Customize.",
   -- beta 56 (LOOK-ONE-ENTRY 3 and 4): a toy the save does not own is a locked card; its pane points at the Toy Egg
   fromEgg="From the Toy Egg",go="Toy Egg",tile="Toy Egg"},
  -- beta 56 (LOOK-ONE-ENTRY 1): a colour swatch read aloud
  -- beta 57: a locked level-gated colour in the row (still sold with Stars at the level)
  swatch={wearing="{name}, wearing",new="{name}, new",locked="{name}, needs {stat} {level}",lockedTotal="{name}, needs total level {count}",
   -- beta 61 row 11 (LOOK-SWATCHES): the "+N" chip past two rows and the colour sheet it opens
   more="{count} more colours",chip="+{count}",sheetCount="{count} colours",done="Done",lockedTap="Locked"},
  -- Beta 54 note 5 (switch toy_daily): the daily Toy Egg, today's toys in colours (the Toy Colour Egg folds in). Never a
  -- clock: "New picks every day".
  toyEgg={name="Toy Egg",title="Today's toys",label="Today's toys",line="New picks every day",
   rest="You have today's toys! New picks tomorrow.",restButton="New picks tomorrow",original="{toy}",
   worn="{item} is out to play!"},
  deck={title="Deck Egg",label="Today's picks",line="New picks every day",rest="You have today's picks! New picks tomorrow.",
   restButton="New picks tomorrow",more="More at the Deck Egg",promise="Plates you own stay yours.",use="Use it!",
   full="Your shelf is full.",fullButton="Shelf full",fromEgg="From the Deck Egg",reason="Plates and balls come from the Deck Egg now.",
   help="Dress up your Pocket Deck. New plates come from the Deck Egg.",worn="{item} in use!",
   description="Yours to keep. Change it any time in Deck style.",plate="Plate",ball="Balls"},
  wings={name="Angel Wings",tab="Back",note="Your own wings rest while these are on"},
  -- the refusals slice 2 adds (RackShop.outcome): every one a kind line, nothing charged
  refuse={broken="Your picks need a moment. Try again later.",pet="Bring your pet out first.",skin="That colour is not yours yet."}},
 -- Onboarding part 2 (ONBOARDING-P2-BRIEF 2, Onboard "teach"): the pointer's labels on the real buttons, a few words
 -- each. Keyboard and gamepad add their key or glyph after the words (TeachPointer).
 teach={dress="Customize!",paint="Tap Paint!",deck="Play!",menu="Open the Menu!",things="All the games!",throw="Throw it!",go="Go!",
  -- Teach more (qa-2026-11-27-beta42/TEACH-MORE-BRIEF): the first field round's tour (DeckTour, with "{n}/{of}"), its tips,
  -- the round-two quests pointer, the colour reset, the snack, stats and wardrobe lessons and Settings > Skip the tips.
  tour1="Do these to win!",tour2="Win before they run out!",level="Tap to change level!",levelSub="Harder pays more ★",
  tipNext="This one's next!",tipChain="Chain! Quick merges score more",tipGoal="One down! Tick them all to win",
  quests="Quests pay extra ★",more="One more thing!",reset="Change your mind? It's free!",snack="Snack time!",feed="Feed {pet}!",
  stats="See {pet} grow!",outfits="Outfits!",skipAll="Skip the tips",count="{n}/{of}",
  skipTitle="No more tips?",skipLine="You can still find everything in the Menu.",skipYes="Skip the tips",skipDone="Tips are off",
  -- Beta 44 (qa-2026-11-28-beta44/ONBOARD-SIMPLIFY-BRIEF): the pet's deck invite, the six-step deck tour, and the Things
  -- to do Customize row's ring on the Colour tab.
  deckInvite="Let's try playing a game!",tourPays="A win pays Stars ★",tourHarder="Harder pays more",
  tourScore="Your high score. Goals win Stars!",tourChain="Merge fast for a chain!",tourQuests="Tap here for quests ★",
  colour="Pick a colour!",
  -- Beta 60 (qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER, Onboard `order3`): the pet's deck invite in the new order, and the
  -- stamp book lesson's pointer (after "Open the Menu!": the hub's Quests tile, the Stamp button, the stamp card).
  deckLearn="Let's learn to play!",stampQuests="Stamps! Get one every day you visit.",stampTap="Tap to stamp!",
  -- beta 61 row 3: why (every stamp pays Stars, the 7th on a card pays 12: StampCard.Rewards)
  stampDaily="Fill the card for a big ★ prize!",
  -- the two onboarding cuts (FABLE-ONBOARD-CUTS, Onboard `tourplay`): the tour's last step hands over the round; then the
  -- ring on the first results' Leave says what waits in the garden (the tuck, the end card's stamp, or just the pet)
  tourPlay="Your turn! Drop one!",leaveEgg="A second egg is waiting!",leaveStamp="One last stamp is waiting!",
  leaveGarden="{pet} is waiting for you!"},
 -- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-BRIEF.md, Onboard `order4`): the Bonus Egg card before the
 -- tuck (its button tucks the nest egg in) and the Favourite line before Roblox's prompt. Never "tomorrow": the egg naps
 -- {hours} h (InfoCards.Pressure).
 onb4={card={title="A second egg!",line="It hatches while you're away.",button="Tuck it in"},
  fav="Favourite the game to find your egg again."},
 -- Section 3 (Onboard "allset2"): the celebration card.
 -- gift: the one-time welcome gift's pill under the stamps, its Stars landing one by one up to 5 (shown only once the
 -- server paid it); giftSub replaces `sub` with it. hatch: the button when the Stars cover the cheapest egg (the fun pass).
 onbAllSet={title="You're all set!",pet="Pet",nest="Nest",stars="Stars",sub="{pet} loves it here.",next="What's next?",gift="+{count} ★ Welcome gift!",
  giftSub="A welcome gift from {pet}.",hatch="Hatch one!",
  -- beta 44: the card at the deck tour's end (its sub-line)
  things="More to try in Things to do!",
  -- beta 60 (`order3`): the course's end card, its four stamps
  done="Tutorial complete!",hatchStamp="Hatch",play="Play",stamp="Stamp",
  -- FABLE-ONBOARD-CUTS (Onboard `stampcard`): the card while today's stamp is due, after it lands, and when it could not save
  stampTitle="One last stamp!",stampSub="One stamp a day. Each one pays Stars!",stampNext="A new stamp waits tomorrow!",
  stampLater="Your stamp is waiting in Quests."},
 -- v1 track A onboarding: coach cards (CoachCards.lua), each shown once ever (coachMask).
 -- A title of three words or fewer and one short line; the game assumes merge-game players.
 coach={effortPay="Good effort",
  skip="Skip",gotIt="Got it",next="Next",
  welcome={title="Hatch your first friend",line="Merge to crack the egg. Stars come with it."},
  firstStars={toast="First round cleared"},
  -- Growth cuts (2026-11-25): with GardenTourCut, the one garden line that replaces the four tour cards.
  sayHi={touch="Tap {pet} to say hi",key="Press E near {pet} to say hi",pad="Press X near {pet} to say hi"},
  -- G2 (RoundTwoNudge): the round-two pill after the first toy; {count} is StarterBonus's first bonus, never typed in.
  roundTwo={bonus="Round two: ★ {count} Welcome bonus",toy="Round two: hatch a toy for {pet}",plain="Play round two on your Pocket Deck"},
  machines={title="Machines",line="Walk up to a glowing machine to use it."},
  hub={title="Pocket menu",key="Press M for every machine, any time.",pad="Press Y for every machine, any time.",touch="Tap Menu for every machine, any time."},
  quest={title="Quests",line="Today's quests pay Stars. Find them in the menu."},
  fillLine={title="Fill line",line="Keep the pile under the line. Stay over it too long and the round ends.",short="Keep the pile under the line"},
  hatch={title="Hatch eggs",line="Spend Stars on eggs. The odds are on every label."},
  style={title="Deck style",line="Faceplates, backgrounds and balls. Looks only."},
  companions={title="Companions",line="Dress up {pet}, swap pets and customize."},
  quests={title="Quests",line="Three a day, three a week. Each one pays Stars."},
  book={title="Collection book",line="Fill the pages as you collect. Every page pays once."},
  park={title="Pet Park",line="{pet} plays here. Three play dates a day pay +4 ★."},
  item={title="An item!",line="Power-up merges earn items. Use one from the item button.",short="Item earned! Use it from Items"},
  questDone={title="Quest done!",line="Claim its Stars in Quests, in the menu."},
  missPay="Goal met",
 },
 -- v1 track B: Settings > "Report a bug / Suggest something" (BugReportSheet).
 -- No contact details, no links out; the note is filtered and only the team reads it.
 report={
  entry="Report a bug / Suggest something",entryShort="Report or suggest",
  title="Tell us",titleShort="Tell us",eyebrow="Settings",
  kind={bug="Bug",suggestion="Suggestion"},
  about="What's it about?",
  category={deck="Pocket Deck",garden="Garden",park="Pet Park",menus="Menus",pets="Pets",stars="Stars",other="Other"},
  note={placeholder="Tell us more (optional)",count="{count}/200",privacy="Don't include names or personal details."},
  send="Send",sending="Sending…",wait="Send again soon",
  pick="Pick what it's about",
  thanks={bug="Thanks! We'll take a look.",suggestion="Ooh, noted. Thank you!",queued="Thanks! It'll go out shortly."},
  reply={limited="That's plenty for now. Try again later.",full="Our mailbox is full today. Try tomorrow.",busy="Still sending the last one…",
   invalid="That didn't send. Try again.",timeout="No answer yet. Try again in a bit."},
 },
 -- Growth cuts (2026-11-25): the TOMORROW strip on the results screen and its garden rail line.
 tomorrow={label="TOMORROW",stamp="Stamp {count}  ★ {reward}",stampPet="Stamp 7  {pet} + ★ {reward}",stampToday="Today's stamp  ★ {reward}",
  quests="{count} new quests",claim="{count} to claim",claimOne="1 to claim",statEggs="{count} Stat Eggs",
  rail="Tomorrow: Stamp {count} ★ {reward} · {quests} new quests",railToday="Today's stamp is waiting  ★ {reward}"},
 stamp={
  title="Stamp card",
  promise="No streaks. Miss a day, lose nothing.",
  next="Today's stamp: ★ {reward}",
  tomorrow="Next stamp tomorrow: ★ {reward}",
  full="Card full. A fresh one tomorrow.",
  button="Stamp today +{reward}",
  done="Stamped for today",
  landed="+{reward} Stars",
 },
 -- QA v2 track R1 (reveal + first session). Welcome pill on the board (longest
 -- first; the pill keeps the first that fits the board), the Hatch eggs footer's
 -- confirm word (the rest of the footer is R2's input.action / input.legend), and the
 -- first Bear's exit button.
 r1={
  welcomePill={wide="Merge to hatch your first friend",mid="Hatch your first friend",narrow="Hatch a friend"},
  hatchHints={hatch="Hatch"},
  reveal={exit="Back"},
 },
 -- QA v2 track R6 (phone Pocket Deck): the caption under the phone B (the item
 -- button) reads Items in a round and Back in a menu.
 phoneDeck={b={items="Items",back="Back"}},
 -- QA v2 track R2 (input): the one control legend for menu footers. Footer chips come
 -- from HintGlyphs (client) per device: gamepad + / A / B / LB, keyboard WASD / ENTER /
 -- BKSP / Q/E, touch none (tap). `legend.<device>` is the line that explains them once
 -- (R1 Hatch eggs footer, R4 Wardrobe / Customize footers); `action.*` names each one.
 input={
  legend={
   gamepad="D-pad moves, A picks, B goes back, LB and RB switch tabs.",
   keyboard="Arrows or WASD move, Enter picks, Backspace goes back, Q and E switch tabs.",
   touch="Tap a card to pick it. The back arrow closes the screen.",
  },
  action={browse="Browse",confirm="Pick",back="Back",tab="Switch tab"},
 },
 -- QA v2 track R3 (menu shell). `help`: each machine's "How it works" cards
 -- (HowItWorks, the ? in every machine header), two or three cards of a title and one
 -- line. `quests`: the redesigned quest rows (what to do, status, the celebration)
 -- and the stamp card's new home on the daily tab.
 r3={
  help={
   button="How it works",eyebrow="How it works",
   done="Got it",close="Close",replay="Tap ? any time to see this again.",
   hatch={title="Hatch eggs",
    a={title="Earn Stars",line="Rounds and quests earn Stars. Open Quests for your once-daily stamp."},
    b={title="Pick an egg",line="Each egg hatches one kind of thing. The odds are on the label."},
    c={title="Hatch it",line="Press Hatch and watch it crack. What comes out is yours to keep."}},
   style={title="Deck style",
    a={title="Faceplates",line="Dress up your Pocket Deck. Fixed prices, no random plates."},
    b={title="Backgrounds",line="Earned by playing, never bought. Pick the one behind your deck."},
    c={title="Balls",line="New looks for the balls. Same sizes, same rules. Only cuter."}},
   companions={title="Companions",
    a={title="Bond hearts",line="Hearts show bond. Petting, rounds and Play dates grow it. Level up to unlock tricks."},
    b={title="Wardrobe",line="Hats and bits to wear, bought with Stars. Looks only."},
    c={title="Customize",line="Use colour jars, add a charm or hand over a toy."},
    d={title="Hatch eggs",line="Toys and colour jars hatch from eggs. Spend Stars at Hatch eggs."}},
   quests={title="Quests",
    a={title="Daily quests",line="Three a day. Play rounds to fill the bars, then claim the Stars."},
    b={title="Stamp card",line="One stamp a day, just for stopping by. Each stamp pays Stars."},
    c={title="A full card",line="Stamp seven pays ★ 12, then a fresh card starts. Miss a day, lose nothing."}},
   -- QA v735 H5: the first-session tour (CoachCards opens it once, in the garden; Show
   -- tips again replays it). Not a machine, so it has no ? and is not in HowItWorks.Order.
   garden={title="Your garden",
    a={title="Machines",line="Walk up to a glowing machine to use it, or tap Menu to open any of them from anywhere."},
    -- QA v775: how to say hi (it was an always-on hint in the garden). One line per input.
    e={title="Say hi to your pet",line="Walk up to your pet and press E to say hi, then hold E to pet it.",
     linePad="Walk up to your pet and press X to say hi, then hold X to pet it.",lineTouch="Tap your pet to say hi, then rub to pet it."},
    b={title="Quests and dailies",line="Open the Menu and pick Quests. Three daily quests and a once-a-day stamp pay Stars."},
    c={title="Customize",line="Open Companions to recolour and dress your pet. New pieces hatch from eggs."},
    f={title="Things to do",line="Find every game in Things to do."}},
   book={title="Collection book",
    a={title="Collect",line="Every ball, plate, outfit and toy you own gets a spot in the book."},
    b={title="Milestones",line="Fill a page to 25, 50, 75 and 100% to claim Stars. Each pays once."},
    c={title="Records",line="Your best rounds and big totals, kept for good."}},
   park={title="Pet Park",
    a={title="Play dates",line="Bring your pet in to play. Three play dates a day pay Stars."},
    b={title="Busy park",line="When every spot is taken, pets mingle and wait their turn."}},
   -- Listed only while the race is on; card d only while its prizes are.
   dash={title="Garden Dash",
    a={title="Run",line="Your pet runs. You help."},
    b={title="Jump",line="Tap Jump at each hoop."},
    c={title="Dash",line="Hold Dash to zoom. Let go to rest."},
    d={title="Stars",line="Finish for 2 Stars, win for up to 5. Five races a day."}}, -- Beta (66): 2 + 3/2/1 for 1st/2nd/3rd
  },
  quests={
   eyebrow="Quests",
   status={notStarted="Not started",toGo="{count} to go",ready="Done! Claim it",claimed="Claimed"},
   claimed="Nice one! +{reward} Stars",
   stamp={title="Today's stamp",line="One stamp a day, just for stopping by.",lineDone="Come back tomorrow for the next one."},
   weekly={title="Weekly bonus",line="Clear all three this week for a bonus."},
   menu="Menu",
  },
  -- The machine hub's tile lines now that the stamp card lives in Quests.
  hub={hatchLine="Eggs and their odds",questsLine="Quests and the daily stamp"},
  tips="Show tips again",
 },
 -- QA v2 track R5 (world + garden): station marker labels. The first time a player walks
 -- up to a station the label reads name + line; after that the name only.
 r5={
  station={
   -- machine: the egg corner's prompt names the machine; its action is `name` (beta 16 B2: "Turn" said nothing).
   Eggs={name="Hatch eggs",line="Spend Stars on new eggs",machine="Egg machine"},
   -- Beta 14 D1 (Fable R2): the onboarding v3 places only. The egg corner retired the nest's line (EggsNest).
   EggsV3={name="Hatch eggs",line="Toys, looks and snacks for your pet"},
   Customize={name="Deck style",line="Faceplates, backgrounds and balls"},
   Journal={name="Companions",line="Dress up and care for your pets"},
   Park={name="Pet Park",line="Pets play here. Play dates pay Stars"},
   Dash={name="Garden Dash",line="Race your pet. It's free!"},
  },
 },
 -- QA v2 track R4 (Wardrobe, Customize, Deck style content). `equipped` / `inUse`: the
 -- worn / used card keeps its button, disabled (R3.5). Wardrobe None cards (R4.2),
 -- the free Original colour card (R4.4) and the "More from eggs" lines (R4.5).
 r4={
  equipped="Equipped",inUse="In use",
  wardrobe={none="None",takeOff="Take off",noneNote="Nothing in this slot",slot="Slot",buyOrWear="Buy or wear"},
  hue={original="Original colour",white="White",free="Free",currentChip="CURRENT",current="Current colour",reset="Reset colour",
   confirmReset="Confirm reset",confirmLine="Press again to reset. It's free.",
   originalMain="{pet}'s first Main colour. Free, any time.",originalSecondary="{pet}'s first Secondary colour. Free, any time."},
  customize={newBadge="NEW",moreMaterials="More materials hatch from Customization Eggs.",moreToys="More toys hatch from Toy Eggs.",
   moreFinishes="More material jars hatch from Customization Eggs.",moreHues="More colour jars hatch from Customization Eggs.",
   -- UI-SPEC-v816 3: Toys are their own Companions screen; Customize keeps Hue, Charm and Material.
   toys={title="Toys",row="Pick a toy and watch your pet play",playing="Playing with {pet}",give="Give to {pet}",owned="{count} OWNED"},
   subtitle="Hue, charm and material",
   -- The Material tab (was Finish; UI-SPEC-v816 2): a read-only Shine / Jelly meter, jar cards
   -- with Use / Max / ×0 pills, the egg link and one Back to original. Keys keep "finish".
   finish={title="Material",look="Look: {look}",original="Original",sheenAxis="Shine",jellyAxis="Jelly",shine="Shine",
    stop="{item} {count}/{total}",jellyCount="{count}/{total}",helper="Use Gloss jars to add shine, Matte jars to soften.",
    pill={use="Use",max="Max",none="×0"},eggLink="Find jars in the Customization Egg ›",noJars="No {item} jars",reset="Back to original",
    already="Already original",clearLine="Back to original from {look}. Free.",empty="Find material jars in the Customization Egg.",
    kept="Kept: {finish}",useJar="Use a {item} jar",maxSheen="This shine is as far as it goes.",maxJelly="This pet is as jelly as it gets.",
    mix="{jelly} {sheen}",jar={gloss="Gloss",matte="Matte",jelly="Jelly"},
    sheen={m3="Chalky",m2="Matte",m1="Soft",zero="Original",p1="Satin",p2="Glossy",p3="Glassy"},
    jelly={s1="Misty",s2="Jelly",s3="Clear Jelly"}}},
 },
 -- Overnight 2026-11-14 (artifacts/overnight-2026-11-14/BUILD-PLAN.md): one block per slice; each lane
 -- writes only inside its own block. e2 = second pet (E), variants = recolours + new tabs (B),
 -- shelf = weekly shelf (C), pool3 = toys / charms / Discoveries (D), bond = bond levels (F).
 e2={
  -- Lane U (E-cli): the earned pet's arrival card (CoachCards, coach bit petArrived) and the
  -- stamp card's tease (StampCardView). All hidden while EarnedPets.enabled("blip") is false.
  arrived={title="A friend arrived!",line="{pet} came to stay in your garden.",sayHi="Say hi"},
  tease={many="Someone's on the way… {count} more stamps",one="Someone's on the way… 1 more stamp",short="Someone's on the way…"},
  hub={none="No companion yet. Play your first rounds to meet your Bear."},
 },
 variants={
  -- Lane U (B-cli): the Wardrobe's new slot tabs and the recolour line on a variant's pane.
  tab={eyewear="Eyewear",cheek="Cheek",wrist="Wrist",ankle="Ankle"},
  note="A new colour of {item}",
  slot={eyewear="Sits on the nose",cheek="A pair, one for each cheek",wrist="A pair, one for each wrist",ankle="A pair, one for each ankle"},
 },
 shelf={
  -- Lane U (C-cli): the weekly shelf chip (shops) and the machine hub line. No countdown.
  -- Beta 37: "This week" now names the weekly full-price pick (ThisWeek); the 20%-off shelf is the Deal.
  chip="Deal −20%",chipShort="−20%",
  line="Deal: {item}",short="20% off",
  status="On this week's shelf",
  deluxe="Deluxe",
 },
 pool3={
  -- Lane U (D-cli): earned charm shapes on the Customize Charm tab.
  charm={
   locked="Locked",earned="Earned",
   heart={rule="Finish the Wardrobe page in the book"},
   star={rule="Claim 4 weekly bonuses"},
   leaf={rule="Collect 14 daily stamps"},
   fallback={rule="Keep playing to earn this charm"},
   -- Customization Egg (plan 2026-11-16 §5.4): Snowflake, Ring and Pebble are rare egg drops.
   dot={rule="Rare in the Customization Egg"},
   ring={rule="Rare in the Customization Egg"},
   pebble={rule="Rare in the Customization Egg"},
   egg={rule="Rare in the Customization Egg"},
   findInEggs="Find in eggs",
   none="No charm yet. Charms are rare in the Customization Egg, or earned.",
  },
 },
 bond={
  -- Lane U (F-cli): bond pips, the level-up toast and the trick names (levels 1-10).
  title="Bond",level="Bond level {count}",short="Lv {count}",max="Lv {count} · more soon",
  levelUp="Bond level {count} · New trick: {name}",levelUpPlain="Bond level {count}",
  trick={l1="Hello",l2="Sit",l3="Wiggle dance",l4="Big stretch",l5="Happy hop",
   -- Follow-up 2026-11-14: levels 6-10 [PLACEHOLDER names].
   l6="Peekaboo",l7="Cosy stretch",l8="Sneezy wiggle",l9="Show-off",l10="Best friends"},
  -- The last level: nothing more is promised.
  top="Lv {count} · Best friends",
 },
 -- v2 S3: the pet stats panel (StatsPanel), the level-up line (StatToasts) and the
 -- results strip. Stat names and tier words are the StatCatalog ids in UICopy form.
 -- v2 pet names (V2-CUTE-ICONS-AND-NAMES-2026-11-20 2.6). The pieces themselves are proper names
 -- in NameCatalog, shown the same to every viewer (never in this table, never translated).
 names={
  title="Name your {pet}",eyebrow="Companions",open="Name",save="Save name",saving="Saving…",saved="Name saved",
  row="Pick name pieces for your pet",rowUnnamed="Not named yet",
  swap="Swap",clear="Clear",
  slots={empty="Pick a piece",optional="Optional",hint="One piece or two. No typing, ever."},
  tab={all="All",starter="Starter",egg="Names Egg",stat="Stats",book="Book"},
  shows={title="Shows",where="When you pet it\nOn its card and stats",own="Each pet has its own name."},
  footer={free="Renaming is free, any time.",account="A piece you unlock is yours for every pet."},
  lock={stat="{stat} {level}",total="TOTAL {count}",anyLevel="ANY STAT {level}",book="BOOK {count}",egg="NAMES EGG"},
  hint={stat="Reach {stat} {level} on any pet to unlock it.",total="Reach a total level of {count} on one pet to unlock it.",
   anyLevel="Reach level {level} in any stat to unlock it.",book="Claim {count} collection book rewards to unlock it.",
   egg="This one hatches from the Names Egg."},
  -- Beta (62) row 8 (Spencer: "we should not be guaranteed to get a new piece every time"): any piece can hatch. The
  -- restricted fixed order still never repeats (fixedLine, all). Beta (63) row 8 (Spencer: "repeats with no refunds" /
  -- "and rarities for names too"): a repeat gives nothing back (dup), and every piece has a rarity: the odds show one
  -- row per tier (tier: "×18" next to its rarity pill and each piece's chance; tierLabel reads it out in full).
  egg={key="Names Egg · {price} Stars",allShort="All pieces collected",title="Names Egg",line="One name piece every egg. Any piece can hatch.",
   per="1 name piece per egg",next="Next: {piece}",nextValue="Next",
   tier="×{count}",tierLabel="{rarity}: {count} pieces, {each} each",
   order="Pieces come in a fixed order, shown before you buy.",fixedLine="No surprises. Your next piece is shown above.",
   randomLine="Rarer pieces are less likely. Odds are for each piece.",buy="Hatch for {price} Stars",hatching="Hatching…",retry="Still saving · tap to check",
   dup="You can get a piece you already have.",
   all="All name pieces collected",notReady="The Names Egg is not ready yet.",close="Close",left="{count} pieces left to find",
   again="Hatch another · {price}"},
  reveal={sticker="NEW NAME PIECE",line="Yours for every pet",use="Use it",done="Done",yours="Renaming is free, any time.",
   -- Beta (62) row 8 ("we should not be guaranteed to get a new piece every time"): a roll of a piece you already have;
   -- beta (63) row 8 ("repeats with no refunds"): no Stars back, so the line is just "Already yours!"
   stickerDup="NAME PIECE",dup="Already yours!",
   -- beta (63) row 8 ("and rarities for names too"): the tag names the piece's rarity, like the other eggs' tags
   stickerTier={common="COMMON NAME PIECE",uncommon="UNCOMMON NAME PIECE",rare="RARE NAME PIECE",epic="EPIC NAME PIECE"}},
  unlocked="New name piece: {piece}",
  -- Beta 61 row 15 ("to be able to see all the names somehow"): the sheet of every piece in the Names Egg.
  sheet={title="Every name piece",count="{found} of {total} found",see="See every piece",yours="Yours",close="Close"},
  reason={PoolChanged="The egg just changed. Check it and tap again.",AllOwned="All name pieces collected",NeedStars="Not enough Stars yet",
   NotOwned="Unlock that piece first",SamePiece="Pick two different pieces",Busy="One moment, then try again",Throttled="One moment, then try again",
   Retrying="Still saving. Try again in a moment.",Timeout="No answer yet. Try again.",default="Couldn't save. Try again."},
 },
 stats={
  title="{pet}'s stats",eyebrow="Companions",open="Stats",chip="Total {count}",row="Levels, Bonus XP and snacks",
  total="Total level",of="/ {total}",nextKeeper="{name} at {count}",topKeeper="Every stat at the top",
  toNext="{count} XP to {target}",max="Top level",bonus="BONUS",
  bonusLeft="2x bonus: {count} XP left today",bonusUsed="Today's 2x bonus is used. Back tomorrow.",
  footer="Levels never go down. Miss a day, lose nothing.",none="Hatch a pet to start its stats.",
  hint={browse="Browse",back="Back"},
  name={heart="Heart",power="Power",energy="Energy",jump="Jump",speed="Speed",smarts="Smarts"},
  tier={seedling="Seedling",sprout="Sprout",bloom="Bloom",fullBloom="Full Bloom",starbloom="Starbloom"},
  keeper="{name} Keeper",gardenStar="Garden Star",
  -- What trains each stat (V2-SCOPE 2.2).
  train={heart="Petting, pet focus, care stations and rounds with your pet beside you.",
   power="Merges and chains on the Pocket Deck. Every merge counts, win or lose.",
   energy="Finishing and winning rounds, goals met and tidy wins. Harder pays more.",
   jump="Pet Park games you start, the daily Play date and playing with friends' pets.",
   speed="Throw and fetch, and toy play in the garden.",
   smarts="Daily and weekly quests, the daily stamp and Collection book finds."},
  levelUp="{name} {count}",levelUpMore="{name} {count} +{target}",
  -- v2 Stat Snacks: the boost on a tile, the pouch and feeding (V2-FEEDING-RUNES 2 and 3).
  boost="{mult}x · {count} XP left",boostMore="{mult}x · {count} XP left · +{more}",
  snacks={open="Snacks",close="Close",title="Snack pouch",count="{count}/{total}",empty="No snacks yet. Hatch a Stat Egg.",feed="Feed",back="Stats",
   name="{stat} {size}",tile="{stat} {size}, {count}",card="{mult}x for your next {count} XP",cardBoost="{stat} has {mult}x · {left} XP left",
   drop="Let go to feed {pet}",tapHint="Tap a snack, then Feed.",eggs="Go to Hatch eggs",
   line="{name} boost: {mult}x for your next {count} XP",favourite="{pet}'s favourite!",
   size={nibble="Nibble",snack="Snack",feast="Feast"},
   reason={InRound="{pet} can't eat during a round",PetBusy="{pet} is busy playing",PetNotOut="Bring {pet} out first",QueueFull="{stat} is already full of boosts",
    StatMaxed="{stat} is at the top",NoSnack="That snack is gone",RevealPending="Open your egg first",Throttled="One bite at a time",Busy="One moment…",
    Timeout="Still saving… check your pouch in a moment.",UnknownSnack="This snack is from a newer update",Retrying="Still saving… check your pouch in a moment.",other="Couldn't feed right now"}},
  results={label="Stats",gain="{name} +{count}",up="{name} +{count} (Lv {target}!)"},
  -- Levels matter S1: the next reward line, the guide, and each reward's words (StatRewards).
  next={free="Next at {level}: {name} · free",gate="Next at {level}: {name} · shop",short="At {level}: {name}",top="Top level"},
  guide={title="{name} guide",open="All {name} rewards",earned="Got it",at="Level {level}",shop="Go to shop",jobs="Also good for",none="More rewards soon"},
  levelUpReward="{name} {count} · {reward}",
  reward={item="{name}",name="Name piece: {name}",trick="New trick: {name}",
   swingCheer="A wave on the swing",swingHigh="Swings higher",slideSpin="A spin on the slide",seesawHop="A hop on the see-saw",
   longThrow="Longer throw in the park",catchHop="A happy catch hop",bookHints="Where-to-find hints in the Book",
   confetti="Confetti merge pop",fizz="Fizz merge pop",bubble="Bubble drop trail",comet="Comet drop trail",
   ready="Ready, steady start",lightning="Lightning lid start"},
 },
 -- Levels matter S4: stat medals and the free Stat Egg each one brings.
 medal={sprout="Sprout medal",bloom="Bloom medal",fullBloom="Full Bloom medal",starbloom="Starbloom medal",
  earned="{name} medal! A free Stat Egg is yours.",eggOne="1 medal egg is waiting.",eggs="{count} medal eggs are waiting."},
 -- QA v685 R10: the daily stamp chip on the Hatch eggs header (a counter; opens Quests).
 stampChip={done="✓ {count}/{total}",open="{count}/{total}",label="Daily stamp"},
 -- QA v685 R6: another player's pet, as a read-only profile card, and the reward-free
 -- hello. The name slot shows the species until Names ships (v2).
 inspect={
  prompt="Inspect",owner="{name}'s pet",bond="Bond level {count}",
  slot={charm="Charm",finish="Material",toy="Toy"},empty="Empty",hidden="Hidden",
  hello="Say hello",sent="Hello!",closer="Come closer",busy="Playing right now",off="Greetings off",wait="In a moment",
  gone="Pet moved on",close="Close",spin="Drag to turn",
  setting={on="Pet greetings: On",off="Pet greetings: Off"},
  -- ASMR-AND-SCALE-LOOK 2 "The setting": the one Vibration switch (beta only; hidden where the device cannot buzz).
  vibration={on="Vibration: On",off="Vibration: Off"},
  -- Toy Shell R1.1: Settings > Menu colours (menus follow the equipped deck, or Classic Shell).
  menuColours={deck="Menu colours: Match my deck",classic="Menu colours: Classic Shell"},
  -- v2 S4: the Stats tab (default) beside the Outfit grid, and Compare.
  tab={stats="Stats",outfit="Outfit"},compare="Compare",you="You {count}",marks="Marks",
  statsPrivate="Levels only. XP, Stars and history stay private.",statsNone="No stats to show yet.",
 },
 -- QA v735 H5: notice cards (NoticeCards.lua). A tap on a top-bar pill (a quest ticker or
 -- an onboarding line) opens one: what it means, what to do next, and one button that goes
 -- there. `pill` is the wording of the pills themselves.
 notice={
  label={what="What it means",next="What to do next"},
  go={quests="Open Quests",hatch="Open Hatch eggs",companions="Open Companions",menu="Open the Menu",show="Show me"},
  -- G2 (ToyPillCopy): firstToy replaces firstSpend while the switch is on; the old keys stay for off.
  pill={tip="Tip: {title}",firstSpend="Hatch your first egg",firstToy="Hatch a toy for {pet}"},
  welcome={title="Your first round",what="Drop balls into the deck. Two of the same kind merge into a bigger one.",
   next="Keep merging to crack the mystery egg. Your first friend hatches from it, with Stars."},
  firstStars={title="Your first Stars",what="Stars are the one wallet. Rounds, quests and the daily stamp all pay them.",
   next="Spend Stars on eggs at Hatch eggs. The Menu lists every machine."},
  locked={title="Not yet",what="The garden and its machines open once you have a pet.",
   next="Win this round to hatch your first friend."},
  machines={title="Machines",what="Each glowing machine in the garden does one job: Hatch eggs, Deck style, Companions and the Pocket Deck.",
   next="Walk up to a machine to use it, or open the Menu to jump to any of them."},
  hub={title="Pocket menu",what="The Menu lists every machine, with Quests, the Collection book and Settings.",
   next="Open it any time: tap Menu, press M, or press Y on a gamepad."},
  quest={title="Quests and dailies",what="Three daily quests, three weekly ones and a once-a-day stamp. They all pay Stars.",
   next="Open the Menu and pick Quests. Stamp the card each day and claim every finished quest."},
  customize={title="Customize your pet",what="Colour jars, charms, toys and outfits change how {pet} looks. Looks only.",
   next="Open Companions and pick Customize or Wardrobe. New pieces hatch from eggs."},
  fillLine={title="Fill line",what="Keep the pile under the line. Stay over it too long and the round ends.",
   next="Merge to make room, and drop each ball next to its match."},
  item={title="An item!",what="Power-up merges earn items. They wait for you on the item button.",
   next="Tap Items to use one when the pile gets tight."},
  questDone={title="Quest done!",what="You finished a quest. Its Stars are waiting to be claimed.",
   next="Open Quests and press Claim. Stars buy eggs at Hatch eggs."},
  questReady={title="Quest done!",what="{quest} is finished. It pays ★ {reward} when you claim it.",
   next="Open Quests and press Claim. Stars buy eggs at Hatch eggs."},
  questClaimed={title="Quest claimed",what="★ {reward} went into your wallet.",
   next="Spend Stars at Hatch eggs, or save up. New daily quests arrive every day."},
  firstSpend={title="Your first egg",what="You have enough Stars for an egg. A Toy Egg hatches a toy for {pet} to carry and play with.",
   next="Open Hatch eggs and choose the Toy Egg. The odds are on every label."},
  -- G2 (ToyPillCopy): the same card in the new words (its `next` is firstSpend.next, NoticeCards.ById.firstToy).
  firstToy={title="A toy for {pet}",what="You have enough Stars for a Toy Egg. It hatches a toy for {pet} to carry and play with."},
  -- Growth cuts (2026-11-25): the garden's Tomorrow line opens this (`next` is the stamp card's promise).
  tomorrow={title="See you tomorrow",what="A new stamp, three new quests and three Stat Eggs arrive every day.",
   next="No streaks. Miss a day, lose nothing."},
  bond={title="Bond grew",what="Hearts show how close you and {pet} are. Each new level unlocks a trick.",
   next="Keep petting, playing rounds and going on Play dates. The hearts are in Companions."},
  -- Things to do: the lines that lead to a game (ThingsTips).
  parkInvite={title="Pet Park",what="{pet} wants to play.",next="Tap Show me and follow the trail to the park."},
  dashIntro={title="Garden Dash",what="Race your pet. It's free!",next="Tap Show me and follow the trail to the race."},
  dashNew={title="New in the garden",what="Garden Dash is open.",next="Race your pet. It's free! Tap Show me to find it."},
  findsIntro={title="Something sparkles",what="Walk {pet} over to sniff it.",next="Tap Show me and follow the trail to it."},
 },
 -- Round 3 (Spencer 2026-11-20): the confirm dialog (ConfirmDialog) for big spends and actions
 -- that can't be undone; it replaces "press again" confirms.
 confirm={cancel="Cancel",yes="Confirm",
  adoptTitle="Adopt the {pet}?",adoptLine="The {pet} comes home with you for ★ {price}.",adoptYes="Adopt ★ {price}",
  buyTitle="Buy {item}?",buyLine="It's yours to keep for ★ {price}.",buyYes="Buy ★ {price}",
  restartTitle="Restart this round?",restartLine="The board starts over from the beginning.",restartYes="Restart",
  quitTitle="Quit to the garden?",quitLine="This round ends now.",quitYes="Quit",
  resetTitle="Reset the colours?",resetLine="Your pet goes back to its first colours. It's free.",resetYes="Reset"},
 -- Stars store access (Spencer 2026-11-21: "clicking the stars icon opens a store to buy stars?"):
 -- the header wallet opens the store; a short buy button opens this card.
 -- Get Stars page, Toy Shell restyle (Fable's brief, artifacts/stars-store-2026-11-21/).
 store={title="Get Stars",eyebrow="Garden",boosts="Boosts",packs="Stars packs",whatYouGet="What you get",
  buy="Buy · R$ {price}",owned="✓ Owned",ownedChip="✓ OWNED",forever="FOREVER",loading="Loading…",soon="Coming soon",opening="Opening…",
  best="BEST VALUE",free="You can always earn Stars free by playing.",thanks="Thank you! This boost is always on.",
  starsRow="Stars",walletAfter="Your wallet after",keepsWorking="Keeps working",foreverValue="Forever",
  sub={doubleStars="Double Stars, forever",supporter="+1 Star every round",starter="{stars} Stars · one per player",pack="{stars} Stars"},
  gets={doubleStars="Every round and quest",doubleStarsValue="2× Stars",supporter="Every finished round",supporterValue="+1 Star"},
  blurb={handful="A little top-up for one more egg.",pouch="Enough Stars for a few eggs.",jar="Lots of Stars for lots of eggs.",chest="The big one."},
  hints={buy="Buy"},banner={stars="+{count} Stars",pass="It's yours!"}},
 starsShort={title="You need ★ {count} more",titleOne="You need ★ 1 more",line="{item} is ★ {price}. Get Stars, or earn them on the Pocket Deck.",
  lineNoItem="Get Stars, or earn them on the Pocket Deck.",buy="Get Stars",earn="Play a round",wallet="Get Stars"},
 -- v2 Bunny (2026-11-19, Sol): adopting the second pet on the Companions Pets page. Free at the
 -- stamp count, or a fixed Star price (never random, never Robux).
 v2={
  adopt={status="ADOPT ★ {price}",line="Free at {need} stamps ({stamps}/{need}), or adopt now",
   button="Adopt for ★ {price}",confirm="Press again to adopt for ★ {price}",short="Needs ★ {price}",saving="Adopting…",
   done="{pet} came home with you!",retry="Still saving… try again in a moment.",failed="Couldn't adopt right now. No Stars were spent.",
   freeStatus="FREE",freeLine="{need} stamps: yours for free",free="Take home free"},
 },
}

-- Dash and Deck UI look (beta 12 QA, DASH-DECK-UI-LOOK section 10): new keys only, in their own block.
do
 local dash=Table.dash
 dash.sub={fun="All pets equal",stats="Your levels count",trial="Solo. Beat the clock"}
 dash.equal="All pets equal in this race"
 dash.band="{band} · Dash level {level}"
 dash.bestShort="Best {best} s"
 dash.label={time="Time",best="Best"}
 dash.result.newBest="New best"
 dash.result.starsShort="+{reward} Stars"
 dash.result.today="{done} of {total} today"
 dash.result.tomorrow="Stars again tomorrow"
 dash.result.saving="Saving…"
 dash.racing="Racing"
 dash.cpu="CPU" -- the tag over a computer pal in Garden Dash (Spencer 2026-12-01, smash tags)
 dash.pad={dash="DASH",jump="JUMP",puff="PHEW!"} -- the HUD pads' words, in capitals as shown (so they localize as is)
 Table.results.inPlace.hatchShort="Hatch"
end
-- "This week" (ThisWeek, GARDEN-PLAY-BRIEF-2 section 8): the wardrobe's weekly pick. Full price, a stated cycle, no
-- countdown and no "last chance" (kids audience): the line says when it comes back, never when it goes.
Table.thisWeek={tab="This week",chip="This week",
 status="This week's pick. Back every {weeks} weeks.",statusShort="Back every {weeks} weeks"}
-- The fruit trees (GARDEN-B38-BRIEF 3b): the prompt at a fruit tree's trunk, and the Guide's one-time pointer to it.
Table.fruit={tree="Fruit tree",shake="Shake",guide="Shake the tree!"}
-- Beta 46 note 12: the reward over my pet when a fruit it ate is saved (FruitPopup): its Heart XP and the stat boost.
Table.fruit.popHeart="+{xp} ♥"
Table.fruit.popStat="+{xp} {stat}"

-- Paint, Shine, Dress (PAINT-SHINE-DRESS-PLAN, Fable's CUSTOMIZE-AUDIT): the Dress up door, its four tabs, paint pots and
-- the renames. Shown only while the Alive `paint` switch is on (PaintCopy maps today's keys onto these); the keys these
-- replace stay, because the switch-off path and live read them. No word from the audit's list (Hue, jar, dose, Main,
-- Secondary, Rose, Tide, Citrus, Iris, Chalky, Satin, Glassy, Misty) appears here (PaintCopy.spec). Beta 60 rows 7 and 8
-- (Spencer 2026-11-30): "Customization Egg", "Customize" and "Materials" are his words now; Dress up is the Wardrobe.
Table.paint={door="Customize",title="Customize",eyebrow="Companions",
 tab={colour="Colour",shine="Materials",outfit="Outfit",charm="Charm"},
 target={main="Body",secondary="Tummy & ears"},
 pot={rose="Pink",tide="Blue",citrus="Yellow",iris="Purple"},
 potName="{colour} pot",
 mix={rose_tide="Violet",citrus_rose="Orange",iris_rose="Magenta",citrus_tide="Green",iris_tide="Indigo",citrus_iris="Coral"},
 status="{count}/5 · ×{stock}",statusMix="{count}/5",statusLocked="{count}/5 · Locked",
 paint="Paint",painting="Painting…",saving="Saving…",retry="Try again",
 -- Spencer, beta (38): pots come only from the Customization Egg (gacha). A swatch with no pot is locked: previewed, never sold.
 hatch="Hatch a Customization Egg",lockedChip="Locked",
 lockedLine="Win it from a Customization Egg.",lockedMix="Needs a {pot}. Win it from a Customization Egg.",
 line="{target} {count} of 5 → {next} of 5",
 lineMix="{colour} mixes {a} and {b}. Next: one {pot}.",
 full="Full",fullLine="{target} is as {colour} as it gets.",
 white="Back to white",whiteLine="Free, any time. {pet} goes back to white here. Pots used stay used.",
 whiteConfirm="Tap again: back to white",whiteConfirmLine="The paint here comes off. Pots used stay used.",
 whiteCurrent="White now",free="Free",current="Current",
 none="No pots yet. Win them from the Customization Egg.",
 reason={NotReady="Paint pots are not ready yet.",NeedStars="You need more Stars.",Throttled="One moment…",Busy="Finishing your last save…",
  RevealPending="Open your new item first.",PriceChanged="The price changed. Check it and tap again.",StackLimit="You have all the pots you can hold.",
  MeetPipFirst="Hatch a pet first.",OperationConflict="That was not saved. Try again.",Retrying="Still saving… your pot will show here.",
  RevisionChanged="Your pots changed. Check them and tap again.",InvalidPot="That was not saved. Try again.",
  NotSold="Pots come from the Customization Egg."},
 shop={looks="Looks",snacks="Snacks"},
 egg={look="Customization Egg",lookLine="Colours, materials and the odd charm",lookDescription="Hatches one paint pot or one material. Now and then, a rare charm.",
  lookPer="1 item per egg",stat="Snack Egg",statDescription="Hatches one training snack. Feed it to your pet: the next XP it earns in that stat counts extra.",
  notReady="Customization Eggs are not ready yet.",statNotReady="Snack Eggs are not ready yet.",snacksEmpty="No snacks yet. Hatch a Snack Egg.",
  statEggs="{count} Snack Eggs",medal="{name} medal! A free Snack Egg is yours.",where="Hatches from the Customization Egg.",charm="Rare in the Customization Egg",
  charmNone="No charm yet. Charms are rare in the Customization Egg, or earned.",kindPot="PAINT POT",kindShine="MATERIAL",shineFor="A material for your pet"},
 shine={title="Material",clear="See-through",soft="Soft",normal="Normal",shiny="Shiny",clear1="A bit see-through",clear2="See-through",clear3="Clear",
  helper="Shiny and Soft move one step. See-through has three.",eggLink="Find more in the Customization Egg ›",empty="Find materials in the Customization Egg.",
  none="None yet",use="Use {item}",reset="Back to normal",already="Already normal",clearLine="Back to normal from {look}. Free.",
  max="As far as it goes.",more="More materials hatch from Customization Eggs.",openSaved="Open saved material"},
 -- Beta 60 row 8: Wardrobe (outfits) and Customize (colours, materials, charms) are two Companions tiles again.
 hub={line="Colours, materials and charms",tile="Pets, wardrobe, customize and toys"},
 coach="Customize {pet}, try on outfits and swap pets.",
 charmTip="Charms take {pet}'s tummy-and-ears colour.\nChange it on the Colour tab.",
 legacy="Your carried egg: choose its free pot once.",
 describe={tide="A pot of sea, caught on a calm day.",iris="Dusk in a pot. Smells faintly of plums."},
 charmOwned="Yours to keep. It floats in your pet's tummy-and-ears colour.",
 promise={hue="One pot, one step of colour. Back to white is free.",finish="One step of material. Normal is free.",
  own="Yours to keep. Pick any colour, any time."},
 more={hues="Win more pots from the Customization Egg."},
 help={line="Colours, materials and charms in Customize. Outfits in the Wardrobe.",title="Customize"},
 notice={title="Customize your pet",next="Tap Customize on your pet. New pieces hatch from eggs.",what="Paint, charms, toys and outfits change how {pet} looks. Looks only."}}
-- Beta 46 note 9: the napping egg's hatch on the machine's reveal stage (NestReveal, GiftStage "nest"), every time, Stars too.
Table.nestReveal={sticker={stars="Stars!",gift="From the Bonus Egg!"},
 stars={name="+{count} Stars",detail="From the Bonus Egg",description="Your Bonus Egg was full of Stars!",ok="Yay!"},
 plusStars="+{count} Stars too",keep="Yours to keep",later="Later",yourPet="your pet",
 wear={description="{pet} is wearing it now!",ok="So cute!"},
 toy={description="A new toy for {pet}!",play="Play!"},
 charm={description="A whole week of Bonus Eggs! It's yours to keep.",ok="Lovely!"}}
-- The Pal Egg (artifacts/pals-2026-12-26/PLAN.md Part 1): the tile's pane, the reveal and the Pets page's cards for the pals
-- still in the egg. {count}: the pals this egg gives in all.
Table.palEgg={title="Pal Egg",label="Who's inside",line="Always a new pal. All {count} in {count} eggs.",lineOne="Always a new pal.",
 rest="You found them all!",restButton="All pals found",free="Your first pal is free!",saved="{pet} is waiting in Companions!",
 rarity={common="Common",uncommon="Uncommon",rare="Rare",epic="Epic",legendary="Legendary"},stamp="LEGENDARY!",
 tag={common="NEW PAL",uncommon="UNCOMMON PAL",rare="RARE PAL",legendary="LEGENDARY PAL"},
 card={status="In the Pal Egg",line="Hatch from the Pal Egg",button="Not found yet"}}
-- INFO-CARD-BRIEF (qa-2026-11-29-beta52, Alive `infocard`): the glass info card (InfoCard, Shared.InfoCards). One line per
-- fact, no full stops; prices, counts and hours always come in as {vars}. No countdowns but the Bonus Egg's own nap.
Table.info={gotIt="Got it",hatch="Hatch",more="More",close="Close",ask="What is this?",price="{price} Stars",free="Free",
 nest={tagline="A free egg, napping in the nest.",naps="Naps {hours} hours, even while you're away",inside="Inside: {item} and {stars} Stars",
  insideKind="Inside: {kind} and {stars} Stars",insideStars="Inside: {stars} Stars",free="Always free",next="Hatch it and a new one naps",
  -- beta 54 note 2: the sleepy Z that floats out of the turning egg (a glyph, never translated)
  z="Z"},
 egg={daily="New picks every day",
  toy={tagline="A toy to carry and chase.",per="1 toy per egg",left="{count} toys left to find",leftOne="1 toy left to find",all="All collected"},
  toycolour={tagline="A new colour for a toy you own.",per="1 colour per egg"},
  -- Beta 54 note 5 (switch toy_daily): the daily Toy Egg's card.
  toyDaily={tagline="Today's toys, each in its own colour.",per="1 toy or toy colour per egg"},
  outfit={tagline="Hats, tees and more for your pet.",per="1 outfit from today's picks",see="Tap a pick to see it on"},
  look={tagline="Colours and materials for your pet.",per="1 paint pot or 1 material",charm="Now and then, a rare charm",odds="Pick it to see the odds"},
  deck={tagline="A new look for your Pocket Deck.",per="1 plate or ball theme"},
  pal={tagline="A new pal for your garden.",per="1 new pal per egg",never="Never one you already have",price="Each pal costs a little more",first="Your first one is free",all="You found them all"},
  stat={tagline="A snack that speeds up training.",per="1 snack per egg",xp="Extra XP in one stat",feast="A Feast within {count} eggs"}},
 thing={
  gift={tagline="A free egg is waiting for you.",where="It's at the egg machine"},
  deck={tagline="Drop balls, win Stars.",merge="Matching balls merge",stars="Stars buy eggs",best="Beat your best score"},
  customize={tagline="Paint it. Pick a material.",pot="Pick a paint pot",shine="Add a material",from="Pots come from the {egg}"},
  dress={tagline="Try on hats, tees and more.",wear="Tap an outfit to wear it",from="Most outfits come from the {egg}",buy="Outfits cost Stars"},
  stats={tagline="See how your pet is growing.",which="Heart, speed and more",snacks="Snacks help a stat grow faster"},
  dash={tagline="Race your pet. It's free!",run="Run, jump and dash",others="Race other players",prizes="Stars races today: {done} of {total}"},
  park={tagline="Pets play together here.",meet="Meet other pets",dates="Play dates: {count} of {target}",pay="Play dates pay Stars"},
  finds={tagline="Little surprises hide in the garden.",trail="Follow the trail"},
  quests={tagline="Small jobs, nice rewards.",today="{done} of {total} done today",pay="Quests pay Stars",miss="Miss a day, lose nothing"},
  book={tagline="Every find goes in your book.",found="{percent}% found",pages="Fill pages for Stars"},
  style={tagline="Dress up your Pocket Deck.",owned="{owned} of {total} styles",from="Most new styles come from the {egg}",buy="New styles cost Stars"}}}

local function freeze(node)
 for _,value in pairs(node)do if type(value)=="table"then freeze(value)end end
 return table.freeze(node)
end
-- The colour system (qa-2026-11-29-beta54/COLOUR-SYSTEM-PLAN.md, switch rack_colours): the Customization Egg (id "paint")
-- as a rack egg, the Colour and Materials tabs' single picks and their answers. New keys only, in their own block. Never a clock: "New colours
-- every day", "They come back".
Table.info.egg.paint={tagline="New colours and materials for your pet.",per="1 colour, material or charm",see="Tap a pick to see it on"}
Table.hatch.egg.paint={name="Customization Egg",line="New colours every day",
	description="Hatches one of today's colours or materials for your pet. Now and then, a charm. Tap a pick to see it on.",
	per="1 colour, material or charm per egg"}
-- Garden guests (slice V1, FABLE-CALLS Job 2 "The tap card"): a guest card's look row, "{item} · {egg}" (the egg names are
-- hatch.egg.outfit / paint / name).
Table.inspect.fromEgg="{item} · {egg}"
-- Beta 57 notes ("dont we need a names egg??"; Spencer: "Yes, add it"): the Names Egg on Hatch eggs (RackShop.namesOdds,
-- InfoCards "name"). The pieces themselves stay proper names in NameCatalog.
Table.hatch.egg.name={name="Names Egg",line="A name piece",
	description="Hatches one name piece. Rarer pieces are less likely, and you can get one you have. Every piece is yours for every pet.",
	per="1 name piece per egg"}
-- Beta (62) row 8: no "never a duplicate" (any piece can hatch); `dup` is the random egg's fact, `never` the fixed order's.
-- Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"): a repeat gives nothing back;
-- `rarity` says the pieces have rarities.
Table.names.egg.shopPer="1 name piece per egg"
Table.info.egg.name={tagline="New names for your pets.",per="1 name piece per egg",never="Never one you have",dup="You can get one you have",
	rarity="Common, uncommon, rare and epic pieces",left="{count} pieces left to find",every="Yours for every pet",all="All collected"}
Table.colours={
	-- Beta (62) row 6 (Spencer: "should be headed today's colors but today's customizations"): the list holds colours,
	-- materials and charms, so its heading and the picks sheet's title say customizations. "colour" stays British elsewhere.
	egg={title="Today's customizations",label="Today's customizations",line="New colours every day",
		rest="You have today's colours! New colours tomorrow.",restButton="New colours tomorrow",
		full="You have so many colours!",fullButton="All full"},
	reveal={use="Use it!",worn="{item} on!",charm="{item} is in your Charm tab!",
		description="Yours to keep. Change it any time in Customize."},
	panel={wear="Paint it",wearing="Wearing",now="Now",find="Find more",saving="Saving…",
		original="Original",originalLine="The colour your pet was born with.",
		oldPaint="Your old paint",oldPaintLine="The paint your pet had before. Pick a colour to change it.",
		line="{family} · {tier}",more="More colours",moreLine="{count} more colours to find in the Customization Egg.",
		moreCount="{count} to find",standard="Standard",standardLine="The material your pet was born with.",
		oldShine="Your old material",oldShineLine="The material your pet had before.",moreShine="More materials",
		moreShineLine="{count} more materials to find in the Customization Egg.",
		-- Beta 60 row 7 (Spencer: "show all the ones that can be unlocked"): a material not found yet, shown locked
		locked="Locked",lockedLine="From the Customization Egg",lockedButton="Customization Egg"},
	family={Reds="Reds",Pinks="Pinks",Oranges="Oranges",Yellows="Yellows",Greens="Greens",Teals="Teals",Blues="Blues",
		Purples="Purples",Browns="Browns",Neutrals="Neutrals",Pastels="Pastels"},
	tier={common="Common",rare="Rare",epic="Epic",sparkle="Sparkle"},
	mat={matte="Soft and flat, like felt.",satin="A soft, wide shine, like a balloon.",gloss="A bright shine, like a candy shell.",
		jelly="See-through, like a gummy.",glassy="Mirror-bright, like a marble.",
		-- beta 61 row 10 (LOOK-MATERIALS): the new finishes
		glitter="Soft and flat, with tiny sparkles.",pearl="A bright shine that shifts its colour.",
		velvet="Soft and fuzzy, with a bright edge.",
		-- Beta (62) row 2 ("Can we build metallic and frosted?")
		metallic="Shiny chrome, with bright reflections.",frosted="Icy and pale, with a frosty coat."},
	reason={Retrying="Still saving… try again.",Busy="Try again in a moment.",Pending="Try again in a moment.",
		Throttled="Try again in a moment.",Oops="That didn't work. Try again.",NotOwned="Find that one in the Customization Egg first.",
		RevealPending="Open your last egg first.",RackBroken="Your colours need a moment. Try again later.",
		NotReady="Not ready yet. Try again later.",InvalidPaint="That didn't work. Try again.",Unowned="Bring your pet out first."},
}
-- Retention slice 6 (artifacts/retention-2026-12-03/SLICE6-PLAN.md, Fable's calls 2026-12-13 and the architect review):
-- the night-one pal in the Bonus Egg (never named in the nest; nest copy never says "tomorrow": {hours} is the egg's
-- real clock), the Bunny's adopt card while it naps there, the Paint Egg on stamp seven, and Days together ("tomorrow"
-- only in days.line: the count really is per game day; the house word is "days", never "streak").
Table.onb3.nest.insidePal="Inside: a new pal!"
Table.onb3.nest.kind.pet="a new pal"
Table.onb3.nest.howPal="{pet}'s egg naps for {hours} hours. Come back to meet a new pal!"
Table.onb3.nest.howPalPlain="This egg naps for {hours} hours. Come back to meet a new pal!"
Table.onb3.nest.tuckedFirstPal="Tucked in! Come back in {hours} hours to meet a new pal."
Table.onb4.card.linePal="A new pal hatches while you're away."
Table.tomorrow.stampEgg="Stamp 7  Paint Egg + ★ {reward}"
-- the architect's T2 cut: the come-back card is a pal variant of the tomorrow rail line (Fable's T1 words)
Table.tomorrow.railPal="A new pal is on the way! It hatches in {hours} h."
Table.tomorrow.railPalMinutes="A new pal is on the way! It hatches in {minutes} min."
Table.tomorrow.railPalUntucked="A new pal is waiting! Tuck the egg in so it can start its nap."
Table.companions.adopt={nestStatus="NAPPING",nestLine="Napping in your Bonus Egg. Hatches in {hours} h.",
 nestLineMinutes="Napping in your Bonus Egg. Hatches in {minutes} min.",nestLineReady="Ready to hatch in your Bonus Egg!",
 nestLineUntucked="In your Bonus Egg. Tuck it in to start its nap."}
Table.companions.adopt.inNest="Your Bunny is in the Bonus Egg! It hatches soon."
Table.days={chip="Day {n}",pop="Day {n}!",title="Day {n}",sub="Days with {pet}",subPlain="Days together",stamps="This week's stamps",
 next="Day {day}: {gift}",gift={toy="a free Toy Egg",paint="a free Paint Egg",outfit="a free Outfit Egg",charm="the Sunny charm"},
 line="Come back tomorrow: Day {next}.",lineAll="Every day together counts. Miss a day, lose nothing.",missed="I missed you!",
 eggReady="Day {day} gift: {gift}! It's at the egg machine.",ready="Ready at the egg machine!",close="Got it"}
-- Retention slice 7 (artifacts/retention-2026-12-03/SLICE7-PLAN.md, Fable's calls 2026-12-13): invites. The word is
-- "friend" (never Roblox's "connection"); nothing asks anyone to post, share a link or leave the game; no line mentions an
-- egg (slice 7 pays nothing). invite.someone stands in when the inviter's name cannot be read. daily.beat is the Daily
-- picker's "Beat Sam" line (the score with thousands separators, the name cut at 12 characters).
Table.invite={pal={title="Show a friend your new pal?"},go="Invite",later="Not now",park="It's quiet today. Invite a friend to play?",
 button="Invite a friend",prompt="Pick a friend to meet your pal!",
 land={here="{name} invited you! They're here in the garden.",away="{name} invited you. Welcome!",joined="{name} is here! They came from your invite."},
 find="Find {name}",someone="A friend"}
Table.daily={beat="Beat {name}: {score}"}
-- Retention slice 10, the Friend Egg (SLICE7-PLAN "Fable calls" 1 and 3, Fable's words). invite.eggLine is the offers'
-- sub-line, only while `invitereward` is on and the inviter has fewer than 3 paid (never promise what the build will not
-- pay). The Friend Egg is the Outfit Egg's own tile: the FRIEND ribbon (translated like FREE), its line and the toasts.
-- No line for a refused or waiting Friend Egg (capped, waitDaily, notFriends, young, full): never "did not count".
Table.invite.eggLine="They get a Friend Egg. You get one when they come back another day."
Table.friendEgg={ribbon="FRIEND",from="A Friend Egg from {name}!",more="{count} Friend Eggs waiting",
 toast={invitee="A Friend Egg from {name}! It's at the egg machine.",inviter="{name} came back! Your Friend Egg is at the egg machine."}}
-- Slice G2 Growing up (artifacts/handoff-2026-12/FABLE-BRIEFS.md 1.2-1.4, Fable's words and caps): the five stage names
-- (12 characters at most), the growth card and the Pets page lines. Never a timer: the day number only.
Table.grow={stage={["1"]="Newborn",["2"]="Little one",["3"]="Scamp",["4"]="Big little",["5"]="Old pal"},
 title="{name} grew!",day="Day {n} with you",now="Now a {stage}",nowLast="An old pal now. Still your baby.",ok="Aww!",
 pane="{stage} · Day {n}",next="Next: {stage} on Day {day}",last="Old pal. Still your baby."}
-- Slice R1 rare-hatch party, Glimmer and Photo (artifacts/handoff-2026-12/FABLE-BRIEFS.md 3, Fable's words and caps).
-- The chat line keeps the exact chance ({chance}); the egg's row, note and "?" line state the flat 1 in 500.
Table.rareHatch.say.glimmer="🌟 {player} hatched a GLIMMER finish! ({chance})"
Table.rack.rarity.glimmer="Glimmer"
Table.rack.sticker.glimmer="Glimmer!"
Table.hatch.result.stamp.glimmer="GLIMMER!"
Table.colours.tier.glimmer="Glimmer"
Table.colours.mat.glimmer="Soft light in three colours. It glows a little in the dark."
Table.colours.glimmer={row="Glimmer finish",note="Glimmer: 0.2% in every Paint Egg. Find it once and it's yours to keep.",
 info="Glimmer is the rarest finish: 1 in 500.",description="One in five hundred. It glows a little in the dark.",
 chip="Glimmer · {chance}"}
Table.rarePhoto={pill="Photo",title="Got it!",share="Share",save="Save",done="Done"}
-- The retention Comeback slice (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 1, Fable's words and caps; PLAN-RETENTION
-- wins): the HUD Day chip (8) and the one Tomorrow line (ComeBack.pick). The nest lines use the egg's real clock and never
-- say "tomorrow"; the days lines may (a day really is a game day). {gift} is days.gift.*. Never "streak".
Table.days.hud="Day {n}"
Table.comeBack={egg="Your Bonus Egg hatches in {hours} h.",eggMinutes="Your Bonus Egg hatches in {minutes} min.",
 milestoneTomorrow="Tomorrow is Day {day}: {gift}!",milestoneSoon="Day {day} is {count} days away: {gift}.",
 grow="{pet} grows a little tomorrow!"}
-- Retention slice 13a (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 5, Fable's words and caps 24 / 56 / 12): the
-- card of your other pal while it roams the garden as a guest ({pet} and {other} are species names). No guest tag.
Table.guest={mine={title="Your {pet}",line="Playing in the garden while {other} is with you.",switch="Switch pal"}}
-- Retention slice 9, away finds (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 2, Fable's words and caps: bubble 24,
-- line 64, things 20, promise 56, open 8). Each thing is a whole phrase with its article. Never a word about "missed".
Table.away={bubble="Look what I found!",line="{pet} found {thing} while you were away! +{count} ★",
 promise="{pet} will look for treasure while you're away.",open="Open",
 thing={pebble="a shiny pebble",acorn="an acorn",feather="a soft feather",shell="a smooth shell",leaf="a curly leaf"}}
-- Retention slice 14, Together (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 7, Fable's words and caps: badge 10,
-- done 32): the round result's payout row for the Together Star (ResultsNudge.togetherRow); `done` on the day's fifth.
-- Never a line on a solo result.
Table.together={badge="Together",done="Together bonus: all 5 today!"}
-- Retention slice 8, pings (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 3, Fable's words and caps: title 34, sub
-- 68, yes 14, no 12; her ping.on line is cut, code review 2). The ask card shows only when Roblox says this player may be asked (never to under-13s).
-- The notification strings themselves live in Creator Hub (Pings.MessageIds), never here.
Table.ping={ask={title="Want a ping when it hatches?",sub="One Roblox notification when your egg is ready. Nothing else.",
 yes="Yes, ping me",no="No thanks"}} -- no "Done!" line: Roblox never says whether the prompt was accepted
-- Retention slice 11 v1, treats (artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 8, Fable's words and caps: give 14,
-- sent 36, got 28, thanks 10, thanked 28, limit 40, friendLimit 48, far 24). `missed` (cap 40) and the sticker names
-- are Opus's, for Fable's review: a treat refused for any other reason (the friend left mid-send, a busy save).
-- {name} is the other player's display name, never typed text.
Table.treat={give="Give a treat",sent="Treat sent to {name}'s pal!",got="A treat from {name}!",thanks="Thanks!",
 thanked="{name} says thanks!",limit="That's all your treats for today.",friendLimit="{name}'s pal has had your treat today.",
 far="Come a little closer.",missed="That treat didn't arrive. Try again.",
 sticker={paw="Paw",heart="Heart",star="Star"}}
-- Batch 2 lane B (artifacts/handoff-2026-12/FABLE-BRIEFS-2.md 1.3 and 6.3, Fable's words and caps: rail 30, findTip 16;
-- chat 44, title 28, line 26, ok 6). The wishing star's rail line and its find's tip; the golden guest's chat line (never a
-- "rare" word, never odds) and the first hello's reveal card.
Table.wish={rail="A wishing star! Make a wish.",findTip="A bit of star"}
Table.golden={chat="✨ A golden guest is visiting the garden!",title="You met the golden guest!",line="New name piece: Golden",ok="Aww!"}
-- Batch 2 lane A, the sprout pot (artifacts/handoff-2026-12/FABLE-BRIEFS-2.md 5.6, Fable's words and caps: prompt.plant 14,
-- prompt.look 6, prompt.pick 10, title 12, seeds 38, rows 24, value 20, none 60, growing 30, foot 48, rim 34, ripe 36, seed
-- 8, teach 48, info 80). `fruit`, `fruitLow`, `time`, `stat`, `far`, `busy` and `close` are Opus's, for Fable's
-- review (the names the lines fill in, and a refused tap). {name} is the pet's catalogue name, never typed text.
Table.pot={prompt={plant="Plant a seed",look="Look",pick="Pick it!"},title="Sprout pot",
 seeds="Seeds: {n}. How long should it grow?",row={quick="Quick berry · 20 min",slow="Slow pear · 4 hours",night="Night fruit · 8 hours",
 golden="Golden fruit · 8 hours"},value="+{xp} {stat} · +{stars} ★",none="No seeds yet. Your first Pocket Deck round each day has one.",
 growing="{fruit} · ripe in {time}",foot="It grows while you're away. It waits for you.",rim="Every 5th night fruit is golden.",
 ripe="{name}'s {fruit} is ripe!",seed="+1 seed",teach="{name} wants to plant something. Tap the pot!",
 info="Seeds come from your first round each day, from finds, and from long naps away.",
 fruit={berry="Berry",pear="Pear",sunset="Night fruit",golden="Golden fruit"},
 fruitLow={berry="berry",pear="pear",sunset="night fruit",golden="golden fruit"},
 time={hours="{n} h",minutes="{n} min",now="a moment"},stat={heart="Heart",power="Power",energy="Energy",jump="Jump",speed="Speed",smarts="Smarts"},
 far="Come a little closer.",busy="Try again in a moment.",close="Close",
 picked="{fruit}! +{stars} ★",
 -- FABLE-COPY-REVIEW-2 item 2 (Fable's words): past the day's pot Stars the rows and the picked line say the XP only.
 valueXp="+{xp} {stat}",pickedXp="{fruit}!",
 -- FABLE-BRIEFS-2 5.5 (Fable's words): the golden fruit's chat line, through the rare hatch queue.
 goldenChat="🍊 {player}'s pal grew a golden fruit!"}
-- Batch 2 lane A, pet slots part A (FABLE-BRIEFS-2.md 7.1, Fable's words and caps: chips 10/14/10, bring 12, header 10,
-- goodbye 12, ask.title 34, ask.line 76, ask.no 8, ask.yes 12, gone 30, back 12). `busy` and `backDone` are Opus's,
-- for Fable's review. {name} is the pal's shown name (its NameCatalog pieces, else the species).
Table.pal={chip={withYou="With you",garden="In the garden",resting="Resting"},bring="Bring along",bringLine="{name} will walk with you.",hint="Choose",header="Your pals",
 goodbye="Say goodbye",ask={title="Say goodbye to {name}?",line="{name} will go and live in the garden. You can bring them back any time.",
 no="Not now",yes="Say goodbye"},gone="{name} is in the garden",back="Bring back",
 busy="Try again in a moment.",backDone="{name} is back!"}
-- Batch 2 lane C (FABLE-BRIEFS-2.md 3.1, 4.3 and 8.1; Fable's words and caps: rareLook.line 36, levelTopup.say99 via the
-- chat queue, hatch3 button 12 / title 24 / line 52 / need 14; the summary card is not built, its keys are gone). The inspect card's Rarest line ("Rarest:
-- Pearl finish · Sparkle"; a finish says "finish", a colour or an outfit piece its own name), the level-99 chat line in
-- the stat's colour, and the Hatch x3 button, ask and summary.
Table.rareLook={line="Rarest: {item} · {tier}",finish="{name} finish",tier={epic="Epic",sparkle="Sparkle",glimmer="Glimmer"}}
Table.levelTopup={say99="🌸 {player}'s {species} reached {stat} 99!"}
Table.hatch3={button="x3 · {price} ★",button2="x2 · {price} ★",title="Hatch 3 {egg}s?",title2="Hatch 2 {egg}s?",
 line="{price} ★ for three. Same odds as one at a time.",line2="{price} ★ for two. Same odds as one at a time.",
 confirm="Hatch 3",confirm2="Hatch 2",cancel="Not now",need="Need {price} ★"}
UICopy.Table=freeze(Table)

local warned={}
local function lookup(key)
 local node=Table
 for part in string.gmatch(key,"[^%.]+")do
  if type(node)~="table"then return nil end
  node=node[part]
 end
 return if type(node)=="string"then node else nil
end
function UICopy.has(key)return lookup(key)~=nil end

-- Pseudo-localization (v1 track C, text-fit check). UICopy.pseudo returns a string about
-- 35% longer (German / French / Portuguese run 20-35% over English) with accented
-- letters, inside [brackets] so a clipped end shows. `{name}` placeholders and rich
-- text <tags> are kept as they are. FeatureFlags.PseudoLocale turns it on for
-- UICopy.get in Studio only (a live server ignores the flag); scripts/LocalizationFit
-- applies UICopy.pseudo to every translatable label on screen instead.
UICopy.PseudoExpansion=.35
local accents={a="à",b="ƀ",c="ç",d="ð",e="é",f="ƒ",g="ĝ",h="ĥ",i="î",j="ĵ",k="ķ",l="ļ",m="ɱ",n="ñ",o="ö",p="þ",q="ǫ",r="ŕ",s="š",
 t="ţ",u="ü",v="ṽ",w="ŵ",x="ẋ",y="ý",z="ž",A="Å",B="Ɓ",C="Ç",D="Ð",E="É",F="Ƒ",G="Ĝ",H="Ĥ",I="Î",J="Ĵ",K="Ķ",L="Ļ",M="Ṁ",N="Ñ",
 O="Ö",P="Þ",Q="Ǫ",R="Ŕ",S="Š",T="Ţ",U="Ü",V="Ṽ",W="Ŵ",X="Ẋ",Y="Ý",Z="Ž"}
local filler={"ŵ","ö","ŕ","ð","š","é"}
function UICopy.pseudo(text)
 if type(text)~="string"or text==""then return text end
 local out,count,i,n={"["},0,1,#text
 while i<=n do
  local c=string.sub(text,i,i)
  local close=if c=="{"then string.find(text,"}",i,true)elseif c=="<"then string.find(text,">",i,true)else nil
  if close then
   table.insert(out,string.sub(text,i,close));i=close+1
  else
   local b=string.byte(text,i)
   local len=if b<0x80 then 1 elseif b<0xE0 then 2 elseif b<0xF0 then 3 else 4
   local ch=string.sub(text,i,i+len-1)
   table.insert(out,accents[ch]or ch);count+=1;i+=len
  end
 end
 -- The padding is its own short words, so wrapping labels can still break it.
 local extra=math.ceil(count*UICopy.PseudoExpansion)-2
 for k=1,extra do table.insert(out,if k%7==1 and k<extra then " "else filler[(k%#filler)+1])end
 table.insert(out,"]")
 return table.concat(out)
end
local pseudoOn=false
local function studio()
 local ok,result=pcall(function()return game:GetService("RunService"):IsStudio()end)
 return ok and result==true
end
do
 local ok,Flags=pcall(require,script.Parent.FeatureFlags)
 pseudoOn=ok and type(Flags)=="table"and Flags.PseudoLocale==true and studio()
end
-- Studio only: specs can turn the pseudo locale on and off for UICopy.get.
function UICopy.setPseudo(on)pseudoOn=on==true and studio()end
function UICopy.pseudoEnabled()return pseudoOn end

-- The string at `key` with `{name}` filled from `vars`. A missing key returns the
-- key itself (and warns once) so a typo shows on screen instead of erroring.
-- Paint, Shine, Dress: the client installs one override (PaintCopy.install) that swaps a key for its `paint.*` key while
-- the switch is on. nil (the server, a spec, the switch off) is today's text, exactly.
local override=nil
function UICopy.setOverride(fn)override=if type(fn)=="function"then fn else nil end
function UICopy.get(key,vars)
 if override then local ok,alt=pcall(override,key);if ok and type(alt)=="string"and lookup(alt)~=nil then key=alt end end
 local text=lookup(key)
 if not text then
  if not warned[key]then warned[key]=true;warn("UICopy: missing key "..tostring(key))end
  return tostring(key)
 end
 if pseudoOn then text=UICopy.pseudo(text)end
 if not vars then return text end
 local filled=string.gsub(text,"{(%w+)}",function(name)
  local value=vars[name]
  if value==nil then return nil end
  return tostring(value)
 end)
 return filled
end
-- The table under `key` (e.g. "hatch.egg"), for callers that hold a frozen copy table.
function UICopy.section(key)
 local node=Table
 for part in string.gmatch(key,"[^%.]+")do
  if type(node)~="table"then return nil end
  node=node[part]
 end
 return if type(node)=="table"then node else nil
end
-- Every leaf key, sorted (specs walk these).
function UICopy.keys()
 local out={}
 local function walk(node,prefix)
  for name,value in pairs(node)do
   local key=if prefix=="" then name else prefix.."."..name
   if type(value)=="table"then walk(value,key)else table.insert(out,key)end
  end
 end
 walk(Table,"")
 table.sort(out)
 return out
end
-- "N Stars short" lines for a shortfall, longest first (callers keep the first that
-- fits, e.g. Kit.fitText). Unknown or no shortfall: the plain server reason.
function UICopy.starsShort(count)
 if type(count)~="number"or count<=0 then return {UICopy.get("shop.reason.needStars")}end
 if count==1 then return {UICopy.get("shop.short.one"),UICopy.get("shop.short.plainOne")}end
 return {UICopy.get("shop.short.many",{count=count}),UICopy.get("shop.short.plain",{count=count})}
end

return UICopy
