#!/usr/bin/env python3
"""Writes data/stories/<id>_<n>.tres (StoryPage, D256): every cast member's story chapters, unlocked by hearts.
Written in English; translated with the localization tools (update_po.py picks up `text`).
  python3 tools/data/story_pages.py
"""
import os

# id -> [(hearts, text), ...]  (chapter 1 for everyone; the regulars' stories go on, cast.md)
STORIES = {
    "c01_hana": [(0, "Hana stops by after class with her friends. She is saving up to buy her little brother a dango for his birthday.")],
    "c02_kenta": [(0, "Kenta runs everywhere, even to buy one rice ball. Today he is racing the river boat and says he almost won.")],
    "c03_mio": [(0, "Mio hides behind her mother's sleeve, but she always points at the dango. She says the pink one tastes like spring.")],
    "c04_fumi": [(0, "Grandma Fumi knows a recipe for everything. She tells you the secret of good miso is patience, and a little song.")],
    "c05_genzo": [(0, "Grandpa Genzo comes every morning for tea. He drinks from an old chipped bowl he carries wrapped in cloth."),
                  (3, "The bowl was his late wife's. She made the tea every morning for forty years; now he makes it for her."),
                  (6, "He asks you to keep the bowl safe on your shelf, so she can watch the market wake up with him.")],
    "c06_yui": [(0, "Yui shops with a baby on her back and a list in her hand. She laughs that the list is always longer than the day.")],
    "c07_sota": [(0, "Sota counts his coins twice before buying anything. He is saving for a real fishing rod, like Old Tetsu's.")],
    "c08_tetsu": [(0, "Old Tetsu trades a story for a cup of tea. Today it is the one about the carp as big as a boat."),
                  (3, "He lost his lucky lure in the lake the year the river froze. He has not caught a big fish since, he says."),
                  (6, "Sota found an old lure in the reeds. Tetsu turned it over in his hands for a long time, and smiled.")],
    "c09_kaito": [(0, "Kaito the travelling merchant buys by the crate. He says your goods are talked about three towns away.")],
    "c10_sakura": [(0, "Sakura sketches the river every day. She says the light on the water is never the same twice.")],
    "c11_ren": [(0, "Ren plays his flute by the bridge. When the market is busy, he plays faster, and the customers walk to the beat.")],
    "c12_daichi": [(0, "Daichi the carpenter has fixed half the roofs in town. He checks your stall's beams with a knock and a nod.")],
    "c13_akane": [(0, "Akane buys sweets as offerings for the hill shrine. She says the fox at the gate likes the red bean ones best.")],
    "c14_shun": [(0, "Shun, the young monk, eats his tofu very slowly. He says every mouthful is a small meditation.")],
    "c15_chiyo": [(0, "Elegant Chiyo only comes when it rains. She says the market sounds kinder under umbrellas.")],
    "c16_haru": [(0, "Haru is walking to every shrine in the land. Your market is a good place to rest his tired feet.")],
    "c17_kotaro": [(0, "Kotaro, the sumo apprentice, orders three of everything. His master says he must grow strong for his first tournament."),
                   (3, "He is nervous about the tournament. You notice he eats even more when he is worried."),
                   (6, "Kotaro won his first bout! He bows to the whole market, and buys everyone a sweet.")],
    "c18_nao": [(0, "Nao writes haiku at the tea house. He counts syllables on his fingers while his tea goes cold."),
                (3, "He is writing a poem for the moon, but every line he tries feels too small for her."),
                (6, "On the night of the full moon he reads you the poem. It is about your lanterns on the water.")],
    "c19_midori": [(0, "Midori-sensei keeps the pharmacy by day and corrects everyone's signs by habit. Your price board passed her test."),
                   (3, "A letter came from a student she taught fifty years ago. She reads it again every lunch break."),
                   (6, "The student is coming to visit. Midori-sensei asks for your best tea, and fixes her hair twice.")],
    "c20_riku": [(0, "Riku the town clerk eats lunch standing up. He says the paperwork misses him if he sits down.")],
    "c21_emi": [(0, "Emi never misses a festival. She asks when the next one is before she even says hello.")],
    "c22_goro": [(0, "Goro the woodcutter grumbles about the prices, then leaves a little extra on the counter when you look away.")],
    "c23_asa": [(0, "Little Asa runs errands for her sick father. She carries the list in both hands so the wind can't take it."),
                (3, "Her father is a little better. He sent you a thank-you, written in a very shaky hand."),
                (6, "Today Asa came with her father, walking slowly together. She did not need the list at all.")],
    "c24_yoshi": [(0, "Yoshi says he is just an ordinary boy, but his ordinary sandals are made of silk."),
                  (3, "He slips away from the big house to come here. At the market nobody bows to him, and he likes that."),
                  (6, "Yoshi has decided what he wants to be: a merchant, like you. He asks to help at the stall one day.")],
    "y01_kitsune_lady": [(0, "Lady Byakko is a messenger of Inari. She buys fried tofu for the shrine foxes, and a little for herself.")],
    "y02_kitsune_kit": [(0, "Konta tries to pay with leaves again. When you smile, the leaves turn into real coins, just this once.")],
    "y03_tanuki": [(0, "Ponkichi haggles over every price for fun, then pays double. He says a good haggle is better than a bargain.")],
    "y04_bakeneko": [(0, "Tama-neko loves fish more than anything. She purrs at the fishmonger's stall until he gives in.")],
    "y05_nekomata": [(0, "Old Mother Nekomata has seen a hundred markets. She says yours has a good warm smell.")],
    "y06_tsuru": [(0, "Tsuru weaves cloth by moonlight. She brings a small square of it, as soft as snow, to thank you for the rice.")],
    "y07_tengu": [(0, "Kurobane brags that he flew over the mountains in one breath. His feathers are still ruffled from the wind.")],
    "y08_moon_rabbit": [(0, "Usagi comes down on full-moon nights to buy rice for her mochi. She says the moon's rice is too dry.")],
    "y09_kamaitachi": [(0, "Hayate never stands still. He has bought, eaten and gone before you finish saying thank you.")],
    "y10_mujina": [(0, "Old Mujina naps on the bench by your stall. He says it is the comfiest bench in the spirit world.")],
    "y11_kame": [(0, "Grandfather Kame came up from the sea palace, very slowly. He says he started out last spring.")],
    "y12_komainu": [(0, "Koma guards the shrine gate by day. At night he comes to the market, still standing very straight.")],
    "y13_kappa": [(0, "Kappa-kun bows so politely that the water on his head nearly spills. He trades cucumbers for your goods.")],
    "y14_zashiki": [(0, "Zashiki-warashi brings luck to the stores she likes. She has been peeking at yours for three nights.")],
    "y15_yuki": [(0, "Yuki, the snow spirit, only buys cold sweets. Where she stands, a little frost blooms on the counter.")],
    "y16_chochin": [(0, "Chochin lights the way for lost travellers. Tonight he is resting his flame by your lanterns.")],
    "y17_karakasa": [(0, "Karakasa hops on his one leg from stall to stall. He likes the rainy nights best.")],
    "y18_ittan": [(0, "Ittan-momen flutters round the stalls like a long white ribbon. He tickles the lanterns as he passes.")],
    "y19_hitotsume": [(0, "Ichi the one-eyed monk loves tofu and tricks. He tries to surprise you, then giggles when you jump.")],
    "y20_kodama": [(0, "Kodama is a tiny tree spirit from the forest edge. She rattles softly when she is happy.")],
    "y21_amabie": [(0, "Amabie visits from the beach to wish the town good health. Children draw her on their doors.")],
    "y22_ao_oni": [(0, "Ao is a big, gentle oni who ducks under every roof. He is shy about his size and speaks in a whisper.")],
    "y23_aka_oni": [(0, "Akko, the little red oni, wants to be friends with humans. She practises her smile in your shop window.")],
    "y24_nurarihyon": [(0, "Nurarihyon, the elder of the yokai, visits only the finest markets. He sips his tea and says nothing, which is high praise.")],
}


def main():
    os.makedirs("data/stories", exist_ok=True)
    for f in os.listdir("data/stories"):
        if f.endswith(".tres"):
            os.remove(os.path.join("data/stories", f))
    n = 0
    for who, pages in STORIES.items():
        for i, (hearts, text) in enumerate(pages, 1):
            t = text.replace('"', '\\"')
            open(f"data/stories/{who}_{i}.tres", "w", encoding="utf-8").write(f'''[gd_resource type="Resource" script_class="StoryPage" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/story/story_page.gd" id="1_s"]

[resource]
script = ExtResource("1_s")
who = &"{who}"
number = {i}
hearts = {hearts}
text = "{t}"
''')
            n += 1
    print(n, "story pages")


main()
