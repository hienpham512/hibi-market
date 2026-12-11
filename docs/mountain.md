# The Mountain (polish-03 #39, D359)

> The owner (11 Dec 2026): "Mountain: wild animals and resources to gather, with deeper areas unlocked as you go (like
> Stardew Valley's mines, floor by floor)." Reading to confirm: **keep it cozy, no blood: wild animals are caught,
> calmed or driven off, never fought.**

The mountain rises behind the woods. It is a place like the Woods (gather with tools, things grow back) with one new
idea: it goes **up in floors**. Each floor is a terrace higher on the mountain with its own finds, animals and look.
A floor opens once you are ready for it, and stays open. Nothing on the mountain can hurt you, take your things, or
end your day; the only "risk" is spending a tool's uses and your time.

## 1. Floors

| Floor | Name | Opens | Look | Finds (tool) | Animals (how) |
| --- | --- | --- | --- | --- | --- |
| 1 | Foothills (山麓) | Town level 4 | grassy terraces, boulders, a spring, a stone path, a small mountain shrine | stone, iron ore, clay (pickaxe); mountain herbs (sickle); wild berries, chestnuts (basket) | serow (calm with goat feed) |
| 2 | Cedar slopes (杉の坂) | level 8 + a rope bridge built (planks, rope) | tall cedars, mist, moss, a waterfall | cedar wood (saw); moss, wasabi (sickle); mushrooms (basket); copper ore (pickaxe) | snow monkeys (drive off with a bell: they drop what they took) |
| 3 | Rocky ridge (岩稜) | level 12 + a mountain lantern lit (charcoal, oil) | bare rock, wind, pine dwarfs, prayer flags | quartz, copper, sulphur (pickaxe); edelweiss-like hakusan flowers (sickle) | mountain hare in winter white, ptarmigan (catch with the net, let go: a page in the book and a feather) |
| 4 | Hot spring valley (湯の谷) | level 16 + the spring house repaired | steam, warm pools, red maples | hot spring eggs (the basket, cooked in the spring), crystal (pickaxe), sulphur | Japanese macaques bathing (calm with fruit: a rare visitor follows you home to the market) |
| 5 | The summit (頂) | level 20 + the summit shrine's offering (rare goods) | above the clouds, sunrise, snow | star stone (rare), gold dust (pickaxe); alpine tea (sickle) | the mountain's guardian spirit (a kitsune-like 山の神): calmed by an offering, it blesses you (a week of better finds) |

Floors 2–5 are a plan; only floor 1 is built now (architecture rule 9: no future milestones early).

## 2. How a visit goes

- The world map's **Mountain** marker (or the woods' path up) takes you to the highest floor you have opened; a
  signpost on each floor takes you up or down a floor (the noren curtain, like every place switch).
- Spots stand among the rocks and trees, as in the Woods: a boulder, an ore vein, a herb clump, a berry bush, an
  animal. Click one: its tool is used (one use), the find goes to the storehouse, the spot grows back after a while
  (longer on higher floors).
- What a spot gives is drawn by the rules by rarity, from `data/mountain/finds` (one file a find, its group, tool,
  amount, tier, regrowth): adding a find needs no code.

## 3. Wild animals (cozy)

| How | Who | What you do | What happens |
| --- | --- | --- | --- |
| Calm | serow, macaques, the guardian | give food (goat feed, fruit, an offering), used up | it settles, leaves a gift (fleece, a rare seed, a blessing), comes back later |
| Drive off | snow monkeys | ring a bell (a tool) | they scamper away and drop what they had picked up |
| Catch and let go | hare, ptarmigan | the net (a tool use) | a page in the Animals book and a feather; it runs off unharmed |

No animal attacks, chases or steals from the player. Nothing bleeds or dies. Monkeys are cheeky, not dangerous.

## 4. Tools

The same tools as the Woods (pickaxe, sickle, basket, saw, net: polish-03 #15, each with limited uses, bought in
stacks at Tama's store), plus a **bell** (floor 2) and **food** used up when calming. No weapons.

## 5. Risks (cozy)

- **Time and tools:** a visit spends tool uses; a higher floor's spots take longer to grow back.
- **Weather:** fog or snow on high floors hides some spots (they show again when it clears). Never damage.
- **Bags:** finds go straight to the storehouse; a full storehouse says so, nothing is lost.
- No stamina bar, no fainting, no losing items: the player can always walk back down.

## 6. Rewards

- Materials the farm, workshops and the craft table need (ore for tools, clay, wood, herbs), more on higher floors.
- Rare finds (rarity tiers like the Woods): crystal, star stone, gold dust, sold at the market or kept for the book.
- Animal gifts: fleece, feathers, a rare visitor for the market (floor 4), a blessing (floor 5).
- Pages in the collection book (Animals, Forest finds… a Mountain section when floors 2+ come).
- Each floor's first visit: XP and a story moment with the floor's keeper (a mountain hermit, the shrine maiden).

## 7. Built now (first small version)

- **Floor 1, the Foothills** (`MountainBase`, `data/mountain/mountain_base.tres` from `tools/data/mountain_layout.py`,
  terrain `data/terrain/mountain_world.tres`): a terrace among steep peaks with rocks and ore veins (pickaxe: stone,
  iron ore, clay), mountain herbs (sickle: yomogi, the rare mountain wasabi), wild berries and chestnuts (basket:
  mulberries, chestnuts), and serows (calmed with goat feed: fleece).
- Opens at Town level 4 (the world map says so before that).
- Spots are `gather:mountain:<index>`; `MarketRules` reads finds per place (`GATHER_PLACES`).
- Not built: floors 2–5, the bell, monkeys, the signposts between floors, the hermit.
