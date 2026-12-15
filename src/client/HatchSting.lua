-- The hatch "treasure" sting (beta 61 row 18; Fable AUDIO-HATCH-STING.md, Spencer: "we need more suspense in the audio
-- for the egg hatch"). An original pentatonic climb with a silent gap before the open (mood reference only: a
-- chest-opening run; never anyone's melody). No new files: existing cues pitch-stepped through Audio:play(name, speed,
-- volume), speed = 2^(semitones / 12). It rides HatchRarityCue's clock as one more layer (HatchRarityCue.new merges it),
-- timed off the burst B, under the tier sting (0.55 to 1) and the foley; the egg_wobble gains came down 30% for it.
--
-- Voice: the note is tip_chime_1 (TipChime's first kalimba variant, one fixed variant so the pitch is ours); under each
-- climb note count_blip an octave down at 0.35 of its gain, for body. Every cue has a single pooled voice
-- (BoardAudio), so each note cuts the one before it (the brief's "if tip_chime rings past 0.3 s, cut each note with
-- the next"); the resolve's second note therefore rides tip_chime_2 (ChordVoice) so it rings with the first. The open:
-- reveal_shimmer; Rare adds snack_boost_sparkle. All five are registered in BoardAudio (TipChime's ids; the shared list).
-- Pure: schedule() takes its random number from the caller (specs in scripts/HatchDrama.spec.lua).
local Sting={}

Sting.Note="tip_chime_1"
Sting.ChordVoice="tip_chime_2" -- a second kalimba voice for notes that sound together (pick by ear in Studio)
Sting.Under="count_blip";Sting.UnderSpeed=.5;Sting.UnderGain=.35
Sting.Shimmer="reveal_shimmer";Sting.Sparkle="snack_boost_sparkle"
Sting.Jitter=.02 -- per hatch, on the base speed only (the intervals stay true)
Sting.Last=.23   -- the last climb note sits this long before B: the held breath has only the creak

-- Lines: semitones above the base, seconds before B (shrinking gaps), the gain from the first note to the last, and
-- what lands on B: resolve notes {semitones, seconds after B, gain}, the shimmer's gain, Rare's sparkle.
local function line(notes,before,gainFrom,gainTo,resolve,shimmer,sparkle,base)
 return table.freeze({notes=table.freeze(notes),before=table.freeze(before),gainFrom=gainFrom,gainTo=gainTo,
  resolve=table.freeze(resolve),shimmer=shimmer,sparkle=sparkle,base=base})
end
Sting.Lines=table.freeze({
 Common=line({0,2,4,7},{.62,.46,.33,.23},.16,.24,{{12,.02,.30}},.20,nil,1.12),
 Uncommon=line({0,2,4,7,9},{.80,.62,.46,.33,.23},.18,.28,{{12,.02,.30},{16,.02,.26}},.28,nil,1.12),
 Rare=line({0,2,4,7,9,12,14},{1.20,.99,.80,.62,.46,.33,.23},.18,.30,{{19,.02,.32},{24,.08,.34}},.34,{at=.15,gain=.30},1.0),
 -- Slice R1 (FABLE-BRIEFS 3.3, the Glimmer reveal): Rare's climb two notes longer, resolving on a three-note chord
 Glimmer=line({0,2,4,7,9,12,14,16,19},{1.62,1.40,1.20,.99,.80,.62,.46,.33,.23},.18,.32,{{24,.02,.32},{28,.08,.30},{31,.16,.28}},.34,
  {at=.15,gain=.30},1.0),
})
Sting.Gains=table.freeze({max=.34}) -- the layer stays under the tier sting (its quietest is 0.55)

local function speedOf(base,semitones)return base*2^(semitones/12)end

-- Pure: the sting's events for one hatch. tier: "Common" | "Uncommon" | "Rare" (anything else: Common). T: the hatch's
-- timing (HatchRarityCue.timing: burst, reduced, streak). u: a number in [0, 1) for the per-hatch jitter. Each event:
-- {at, cue, speed, gain, pre = true, layer = "sting"}; none before 0. Reduced Motion: the last two climb notes and the
-- resolve; a streak (a hatch within 20 s of the last): the last three and the resolve.
function Sting.schedule(tier,T,u)
 local L=Sting.Lines[tier]or Sting.Lines.Common
 local B=T.burst or 0
 local base=L.base*(1+(((u or .5)*2)-1)*Sting.Jitter)
 local out={}
 local function add(at,cue,speed,gain)
  table.insert(out,{at=math.max(0,at),cue=cue,speed=speed,gain=gain,pre=true,layer="sting"})
 end
 local n=#L.notes
 local keep=if T.reduced then 2 elseif T.streak then 3 else n
 for i=n-keep+1,n do
  local share=if n>1 then(i-1)/(n-1)else 1
  local gain=L.gainFrom+(L.gainTo-L.gainFrom)*share
  local speed=speedOf(base,L.notes[i])
  local at=B-L.before[i]
  add(at,Sting.Note,speed,gain)
  add(at,Sting.Under,speed*Sting.UnderSpeed,gain*Sting.UnderGain)
 end
 for index,r in ipairs(L.resolve)do
  -- the resolve's second note takes the second voice (one pooled voice per cue), so it rings with the first
  add(B+r[2],if index>1 then Sting.ChordVoice else Sting.Note,speedOf(base,r[1]),r[3])
 end
 add(B+.02,Sting.Shimmer,1,L.shimmer)
 if L.sparkle then add(B+L.sparkle.at,Sting.Sparkle,1,L.sparkle.gain)end
 table.sort(out,function(a,b)return a.at<b.at end)
 return out
end
-- Every cue the sting plays (BoardAudio must register each).
function Sting.cues()return {Sting.Note,Sting.ChordVoice,Sting.Under,Sting.Shimmer,Sting.Sparkle}end

return table.freeze(Sting)
