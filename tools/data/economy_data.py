#!/usr/bin/env python3
"""Writes the economy's data (docs/economy.md; times shortened for the first playable): data/items/<id>.tres (crops and
products) and data/recipes/<id>.tres. Run again after editing the tables (balance edits can also be made in the
.tres files, which this script then overwrites).

  python3 tools/data/economy_data.py
"""
import os

# id, name, kind, price, colour, grow s, seed, harvest, paddy, unlock, xp, store
CROPS = [
    ("rice", "Rice", 3, (0.95, 0.92, 0.80), 40, 1, 3, True, 1, 1, "vegetable"),
    ("daikon", "Daikon", 6, (0.95, 0.95, 0.90), 60, 2, 3, False, 1, 2, "vegetable"),
    ("cabbage", "Cabbage", 7, (0.62, 0.80, 0.44), 80, 2, 3, False, 1, 2, "vegetable"),
    ("soybeans", "Soybeans", 10, (0.86, 0.78, 0.50), 120, 3, 3, False, 2, 4, "vegetable"),
    ("tea_leaves", "Tea leaves", 15, (0.42, 0.62, 0.32), 180, 5, 3, False, 2, 6, "vegetable"),
    ("azuki", "Azuki beans", 22, (0.62, 0.24, 0.24), 240, 6, 3, False, 3, 8, "vegetable"),
    ("wheat", "Wheat", 20, (0.92, 0.80, 0.48), 200, 4, 3, False, 4, 7, "vegetable"),
    ("sweet_potato", "Sweet potato", 30, (0.72, 0.36, 0.48), 270, 5, 3, False, 5, 10, "vegetable"),
    ("sesame", "Sesame", 36, (0.95, 0.90, 0.78), 300, 6, 3, False, 6, 12, "vegetable"),
    ("kabocha", "Kabocha", 46, (0.92, 0.50, 0.17), 360, 8, 3, False, 7, 15, "vegetable"),
    ("strawberry", "Strawberries", 58, (0.90, 0.28, 0.30), 420, 10, 3, False, 8, 19, "vegetable"),
    # D254: seasonal crops (planted only in their season; already planted ones finish)
    ("bamboo_shoot", "Bamboo shoots", 26, (0.70, 0.52, 0.30), 200, 4, 3, False, 2, 6, "vegetable"),
    ("sakura_leaf", "Sakura leaves", 18, (0.50, 0.66, 0.36), 150, 3, 3, False, 2, 5, "vegetable"),
    ("edamame", "Edamame", 16, (0.50, 0.74, 0.32), 120, 3, 3, False, 2, 4, "vegetable"),
    ("cucumber", "Cucumbers", 14, (0.30, 0.52, 0.26), 100, 2, 3, False, 1, 3, "vegetable"),
    ("eggplant", "Eggplants", 24, (0.30, 0.16, 0.38), 180, 4, 3, False, 3, 6, "vegetable"),
    ("watermelon", "Watermelon", 70, (0.24, 0.50, 0.26), 480, 10, 2, False, 5, 18, "vegetable"),
    ("chestnut", "Chestnuts", 40, (0.48, 0.28, 0.16), 300, 6, 3, False, 4, 10, "vegetable"),
    ("matsutake", "Matsutake", 90, (0.56, 0.38, 0.26), 420, 12, 2, False, 6, 20, "vegetable"),
    ("napa_cabbage", "Napa cabbage", 12, (0.84, 0.90, 0.64), 100, 2, 3, False, 1, 3, "vegetable"),
    ("yuzu", "Yuzu", 34, (0.96, 0.80, 0.24), 260, 6, 3, False, 3, 8, "vegetable"),
    # D254: rare seeds (never in the seed shop: they drop from orders and customers, or the trader ship sells them)
    ("golden_rice", "Golden rice", 30, (0.98, 0.80, 0.24), 120, 0, 3, True, 1, 8, "vegetable"),
    ("black_soybean", "Black soybeans", 60, (0.24, 0.20, 0.20), 200, 0, 3, False, 1, 12, "vegetable"),
    ("white_strawberry", "White strawberries", 180, (0.98, 0.94, 0.88), 420, 0, 3, False, 1, 30, "vegetable"),
    ("purple_carrot", "Purple carrot", 45, (0.50, 0.22, 0.48), 180, 0, 3, False, 1, 10, "vegetable"),
    ("ancient_tea", "Ancient tea", 110, (0.24, 0.40, 0.26), 360, 0, 3, False, 1, 22, "vegetable"),
]
SEASON = {"bamboo_shoot": "spring", "sakura_leaf": "spring", "edamame": "summer", "cucumber": "summer", "eggplant": "summer",
          "watermelon": "summer", "chestnut": "autumn", "matsutake": "autumn", "napa_cabbage": "winter", "yuzu": "winter"}
RARE = {"golden_rice", "black_soybean", "white_strawberry", "purple_carrot", "ancient_tea"}
PRODUCTS = [
    # D529 (the owner: "the attraction stalls should sell goods"): two goods each, made on the farm
    ("wagasa", "Paper umbrella", 310, (0.86, 0.32, 0.26), 4, "umbrella"),
    ("janome", "Bull's-eye umbrella", 720, (0.20, 0.26, 0.48), 5, "umbrella"),
    ("omamori", "Omamori charm", 300, (0.82, 0.18, 0.24), 3, "charms"),
    ("ema", "Ema plaque", 110, (0.80, 0.64, 0.42), 3, "charms"),
    ("omikuji", "Omikuji slip", 95, (0.96, 0.94, 0.86), 2, "fortune"),
    ("daruma", "Daruma doll", 190, (0.84, 0.14, 0.14), 4, "fortune"),
    ("kitsune_mask", "Fox mask", 140, (0.98, 0.96, 0.92), 4, "masks"),
    ("hyottoko_mask", "Hyottoko mask", 120, (0.92, 0.74, 0.56), 4, "masks"),
    ("kingyo_bowl", "Goldfish bowl", 300, (0.70, 0.86, 0.94), 4, "goldfish"),
    ("furin", "Wind chime", 160, (0.62, 0.82, 0.94), 3, "goldfish"),
    ("chochin_lantern", "Paper lantern", 500, (0.90, 0.30, 0.20), 4, "lanterns"),
    ("andon_lamp", "Andon lamp", 520, (0.96, 0.86, 0.62), 5, "lanterns"),
    ("yunomi", "Tea cup", 90, (0.58, 0.50, 0.42), 3, "pottery"),
    ("donburi", "Rice bowl", 130, (0.26, 0.36, 0.56), 4, "pottery"),
    ("sake_bottle", "Sake", 160, (0.94, 0.94, 0.90), 4, "sake"),
    ("umeshu", "Umeshu", 260, (0.86, 0.62, 0.26), 5, "sake"),
    ("uchiwa", "Uchiwa fan", 290, (0.30, 0.46, 0.78), 3, "fans"),
    ("kite", "Kite", 170, (0.90, 0.36, 0.22), 4, "fans"),
    ("mochi", "Mochi", 15, (0.98, 0.95, 0.90), 1, "sweets"),
    ("dango", "Dango", 70, (0.95, 0.75, 0.80), 3, "sweets"),
    ("green_tea", "Green tea", 38, (0.55, 0.72, 0.42), 2, "tea"),
    ("matcha", "Matcha", 80, (0.42, 0.66, 0.30), 4, "tea"),
    ("tofu", "Tofu", 45, (0.98, 0.97, 0.92), 2, "tofu"),
    ("senbei", "Senbei", 42, (0.80, 0.58, 0.32), 3, "sweets"),
    ("hojicha", "Hōjicha", 58, (0.55, 0.36, 0.22), 3, "tea"),
    ("imo_yokan", "Imo yōkan", 135, (0.92, 0.70, 0.30), 4, "sweets"),
    ("aburaage", "Aburaage", 100, (0.88, 0.66, 0.34), 4, "tofu"),
    ("taiyaki", "Taiyaki", 110, (0.82, 0.56, 0.28), 5, "sweets"),
    ("sesame_tea", "Sesame barley tea", 150, (0.70, 0.55, 0.38), 5, "tea"),
    ("ichigo_daifuku", "Ichigo daifuku", 220, (0.98, 0.86, 0.88), 6, "sweets"),
    ("egg", "Eggs", 12, (0.98, 0.92, 0.80), 1, "vegetable"),
    ("milk", "Milk", 20, (0.98, 0.98, 0.96), 2, "vegetable"),
    ("purin", "Purin", 80, (0.96, 0.82, 0.42), 4, "sweets"),
    # polish-03 #19: what the new pens give, and the feed mill's new feeds
    ("duck_egg", "Duck eggs", 18, (0.90, 0.92, 0.86), 2, "vegetable"),
    ("honeycomb", "Honeycomb", 34, (0.96, 0.74, 0.26), 3, ""),
    ("goat_milk", "Goat milk", 28, (0.98, 0.97, 0.92), 3, "vegetable"),
    ("wool", "Wool", 30, (0.94, 0.92, 0.86), 3, ""),
    ("angora", "Angora wool", 40, (0.98, 0.96, 0.96), 4, ""),
    ("duck_feed", "Duck feed", 8, (0.84, 0.76, 0.48), 1, ""),
    ("goat_feed", "Goat feed", 10, (0.66, 0.74, 0.40), 1, ""),
    ("sheep_feed", "Sheep feed", 10, (0.78, 0.74, 0.46), 1, ""),
    ("rabbit_feed", "Rabbit feed", 8, (0.80, 0.70, 0.40), 1, ""),
    # polish-03 #20: the new farm factories' goods (farm goods, not market cooking)
    ("jam", "Berry jam", 85, (0.50, 0.16, 0.36), 4, "sweets"),
    ("marmalade", "Citrus marmalade", 95, (0.98, 0.62, 0.18), 4, "sweets"),
    ("honey", "Honey", 75, (0.96, 0.70, 0.18), 4, "sweets"),
    ("beeswax", "Beeswax", 120, (0.96, 0.84, 0.46), 3, ""),
    ("candle", "Beeswax candles", 290, (0.98, 0.90, 0.66), 5, ""),
    ("tsukemono", "Tsukemono", 60, (0.88, 0.80, 0.36), 3, "vegetable"),
    ("soap", "Goat milk soap", 160, (0.96, 0.92, 0.84), 5, ""),
    ("dye", "Hydrangea dye", 70, (0.30, 0.38, 0.72), 4, ""),
    ("cloth", "Woollen cloth", 110, (0.86, 0.82, 0.74), 6, ""),
    ("dyed_cloth", "Dyed cloth", 230, (0.26, 0.34, 0.64), 8, ""),
    ("charcoal", "Charcoal", 36, (0.16, 0.15, 0.15), 2, ""),
    ("matcha_latte", "Matcha latte", 85, (0.66, 0.80, 0.52), 4, "tea"),
    ("castella", "Castella", 115, (0.96, 0.78, 0.36), 5, "sweets"),
    # D253 (the owner: dishes eaten hot or fresh are cooked at their stalls; the farm makes ingredients): the stores
    # below are the stall's family (TownBuildingData.sells): sushi stall "fish", noodle shop "noodle", yakitori "grill"
    ("onigiri", "Nori onigiri", 40, (0.96, 0.95, 0.90), 5, "fish"),       # the sushi stall's
    ("clam_soup", "Clam miso soup", 95, (0.78, 0.62, 0.40), 7, "noodle"),
    ("tamagoyaki", "Tamagoyaki", 55, (0.98, 0.84, 0.40), 3, "fish"),
    ("yaki_onigiri", "Yaki onigiri", 65, (0.86, 0.66, 0.40), 3, "grill"),  # the yakitori stall's charcoal grill
    ("grilled_ayu", "Grilled ayu", 50, (0.72, 0.62, 0.50), 4, "grill"),
    ("carp_kabayaki", "Carp kabayaki", 85, (0.62, 0.38, 0.22), 5, "grill"),
    ("tai_shioyaki", "Grilled bream", 88, (0.94, 0.62, 0.52), 6, "grill"),
    ("inari", "Inari sushi", 130, (0.86, 0.62, 0.32), 5, "fish"),           # the sushi bench's (D99)
    ("ayu_zushi", "Ayu sushi", 80, (0.70, 0.74, 0.72), 5, "fish"),
    ("tai_nigiri", "Sea bream nigiri", 110, (0.96, 0.66, 0.58), 7, "fish"),
    ("norimaki", "Norimaki", 70, (0.20, 0.30, 0.22), 6, "fish"),
    ("udon", "Udon", 110, (0.97, 0.93, 0.82), 5, "noodle"),                  # the noodle shop's (D253)
    ("tsukimi_udon", "Tsukimi udon", 110, (0.98, 0.86, 0.50), 6, "noodle"),
    ("kitsune_udon", "Kitsune udon", 190, (0.88, 0.66, 0.34), 8, "noodle"),
    ("houtou", "Kabocha hōtō", 160, (0.86, 0.62, 0.30), 8, "noodle"),
    ("iburigakko", "Iburigakko", 45, (0.70, 0.50, 0.28), 5, "fish"),        # the smokehouse's (D101)
    ("kunsei_tamago", "Smoked eggs", 60, (0.72, 0.50, 0.30), 5, "fish"),
    ("smoked_ayu", "Smoked ayu", 65, (0.62, 0.42, 0.24), 6, "fish"),
    ("smoked_carp", "Smoked carp", 85, (0.70, 0.40, 0.22), 8, "fish"),
    # D253: the farm's new ingredients (they keep; some are sold as they are)
    ("miso", "Miso", 40, (0.72, 0.52, 0.30), 3, "tofu"),
    ("soy_sauce", "Soy sauce", 45, (0.30, 0.18, 0.12), 3, "tofu"),
    ("anko", "Sweet bean paste", 50, (0.42, 0.18, 0.18), 3, "sweets"),
    ("noodle_dough", "Noodle dough", 45, (0.96, 0.92, 0.80), 3, ""),
    ("umeboshi", "Umeboshi", 55, (0.80, 0.24, 0.26), 4, "fish"),
    ("dashi", "Dashi stock", 105, (0.86, 0.72, 0.46), 5, ""),
    # D253: the new stalls' dishes (cooked at their stall)
    ("takoyaki", "Takoyaki", 85, (0.80, 0.56, 0.30), 5, "takoyaki"),
    ("oden", "Oden", 95, (0.86, 0.70, 0.46), 6, "oden"),
    ("gyoza", "Gyoza", 80, (0.92, 0.80, 0.58), 5, "gyoza"),
    ("okonomiyaki", "Okonomiyaki", 110, (0.72, 0.46, 0.28), 6, "okonomiyaki"),
    ("tempura", "Tempura", 130, (0.96, 0.80, 0.46), 6, "tempura"),
    ("kakigori", "Kakigōri", 60, (0.96, 0.62, 0.40), 4, "kakigori"),
    ("ebi_gyoza", "Shrimp gyoza", 250, (0.93, 0.78, 0.62), 6, "gyoza"),  # D1045
    ("harumaki", "Spring rolls", 130, (0.85, 0.62, 0.30), 5, "gyoza"),  # D1045
    ("ichigo_kakigori", "Strawberry kakigōri", 155, (0.95, 0.45, 0.52), 5, "kakigori"),  # D1045
    ("uji_kintoki", "Uji kintoki", 75, (0.50, 0.68, 0.36), 4, "kakigori"),  # D1045
    ("furofuki_daikon", "Furofuki daikon", 70, (0.92, 0.86, 0.70), 5, "oden"),  # D1045
    ("mitarashi_dango", "Mitarashi dango", 75, (0.78, 0.52, 0.24), 4, "sweets"),  # D1105
    ("goma_dango", "Goma dango", 105, (0.26, 0.24, 0.24), 5, "sweets"),  # D1105
    ("custard_taiyaki", "Custard taiyaki", 115, (0.92, 0.74, 0.36), 5, "sweets"),  # D1105
    ("matcha_taiyaki", "Matcha taiyaki", 230, (0.50, 0.62, 0.30), 7, "sweets"),  # D1105
    ("mochi_kinchaku", "Mochi kinchaku", 145, (0.80, 0.60, 0.32), 5, "oden"),  # D1045
    ("hiroshimayaki", "Hiroshima okonomiyaki", 125, (0.72, 0.48, 0.26), 6, "okonomiyaki"),  # D1045
    ("monjayaki", "Monjayaki", 80, (0.78, 0.62, 0.40), 6, "okonomiyaki"),  # D1045
    ("ikayaki", "Grilled squid", 105, (0.70, 0.36, 0.22), 5, "takoyaki"),  # D1045
    ("akashiyaki", "Akashiyaki", 215, (0.96, 0.84, 0.52), 6, "takoyaki"),  # D1045
    ("ebi_tempura", "Shrimp tempura", 220, (0.95, 0.76, 0.42), 6, "tempura"),  # D1045
    ("kakiage", "Kakiage", 135, (0.86, 0.66, 0.34), 6, "tempura"),  # D1045
    ("hamaya", "Hamaya arrow", 130, (0.95, 0.93, 0.88), 4, "charms"),  # D1045
    ("sensu", "Folding fan", 330, (0.40, 0.30, 0.62), 4, "fans"),  # D1045
    ("maneki_neko", "Maneki-neko", 230, (0.97, 0.95, 0.92), 5, "fortune"),  # D1045
    ("yoyo_balloon", "Water yo-yo", 120, (0.40, 0.66, 0.92), 3, "goldfish"),  # D1045
    ("toro_nagashi", "Floating lantern", 540, (0.98, 0.80, 0.46), 5, "lanterns"),  # D1045
    ("oni_mask", "Oni mask", 220, (0.80, 0.20, 0.18), 4, "masks"),  # D1045
    ("tokkuri", "Sake flask", 75, (0.62, 0.55, 0.46), 4, "pottery"),  # D1045
    ("yuzushu", "Yuzu liqueur", 240, (0.96, 0.84, 0.30), 5, "sake"),  # D1045
    ("higasa", "Sun parasol", 330, (0.92, 0.72, 0.78), 4, "umbrella"),  # D1045
]
# The orchard's fruit (kind 2, D89): id, name, price, colour, unlock, xp, store
FRUITS = [
    ("ume", "Ume plums", 10, (0.74, 0.84, 0.36), 2, 3, "vegetable"),
    ("persimmon", "Persimmons", 16, (0.98, 0.55, 0.20), 3, 4, "vegetable"),
    ("mikan", "Mikan", 14, (1.0, 0.64, 0.18), 4, 4, "vegetable"),
    ("yusura", "Yusura cherries", 12, (0.90, 0.16, 0.18), 3, 3, "vegetable"),   # (D137: Hibi Town's berry bushes)
    ("kuwa", "Mulberries", 15, (0.34, 0.12, 0.26), 5, 4, "vegetable"),
    # polish-03 #17: the new trees' and plants' fruit and flowers
    ("momo", "Peaches", 24, (0.98, 0.66, 0.58), 5, 5, "vegetable"),
    ("banana", "Bananas", 20, (0.98, 0.86, 0.30), 6, 4, "vegetable"),
    ("blueberry", "Blueberries", 18, (0.30, 0.36, 0.66), 4, 4, "vegetable"),
    ("kiku", "Chrysanthemums", 16, (0.98, 0.84, 0.30), 2, 3, ""),
    ("ajisai", "Hydrangeas", 20, (0.48, 0.56, 0.90), 4, 4, ""),
]
# The gathering edge's materials (kind 3): id, name, price, colour
MATERIALS = [
    ("wood", "Wood", 4, (0.52, 0.36, 0.24)),
    ("bamboo", "Bamboo", 4, (0.62, 0.74, 0.40)),
    ("stone", "Stone", 4, (0.72, 0.70, 0.66)),
    ("cow_feed", "Cow feed", 6, (0.80, 0.70, 0.42)),   # (the feed mill's: D97)
    # D223 (Hay Day-style): building materials and tools, dropped by harvests, workshops and customers (Materials)
    ("plank", "Plank", 12, (0.74, 0.54, 0.32)),
    ("nail", "Nails", 12, (0.44, 0.44, 0.46)),
    ("rope", "Rope", 12, (0.88, 0.76, 0.46)),
    ("land_deed", "Land deed", 30, (0.96, 0.92, 0.82)),
    ("axe", "Axe", 20, (0.62, 0.64, 0.68)),
    ("saw", "Saw", 20, (0.74, 0.76, 0.80)),
    ("pickaxe", "Pickaxe", 20, (0.50, 0.50, 0.54)),
    # polish-01 item 26: the forest's finds (herbs by the path, beetles caught with the net)
    ("yomogi", "Yomogi herbs", 6, (0.42, 0.58, 0.40)),
    ("kabutomushi", "Rhinoceros beetle", 18, (0.30, 0.16, 0.08)),
    # polish-02 #31: the forest's new finds (data/forest/finds), priced by rarity
    ("koke", "Moss", 10, (0.40, 0.56, 0.30)),
    ("suzumushi", "Bell cricket", 10, (0.20, 0.16, 0.12)),
    ("kuwagata", "Stag beetle", 32, (0.14, 0.10, 0.08)),
    ("hotaru", "Firefly", 55, (0.95, 0.85, 0.30)),
    ("tamamushi", "Jewel beetle", 90, (0.20, 0.62, 0.40)),
    ("oomurasaki", "Emperor butterfly", 160, (0.44, 0.34, 0.80)),
    # polish-03 #16: the forest's things gathered with the pickaxe, the shovel and the trap
    ("clay", "Clay", 8, (0.66, 0.56, 0.46)),
    ("iron_ore", "Iron ore", 30, (0.40, 0.34, 0.30)),
    ("hare", "Wild hare", 45, (0.62, 0.50, 0.38)),
]
# Polish-02 #34: goods from other lands, brought by the trader ship and sold in the Import shop (kind 1, no
# recipe: never asked for by orders): id, name, price, colour, xp, store
IMPORTS = [
    ("porcelain", "Chinese porcelain", 95, (0.86, 0.90, 0.96), 6, "imported"),
    ("silk", "Silk cloth", 130, (0.86, 0.36, 0.42), 7, "imported"),
    ("glassware", "Dutch glassware", 115, (0.70, 0.86, 0.90), 7, "imported"),
    ("kokuto", "Ryukyu brown sugar", 48, (0.36, 0.22, 0.12), 4, "imported"),
]
# The waters' catch (kind 4, D92): id, name, price, colour, unlock, xp, water
# D662 (the owner: "fishing like Hibi Town: fish shadows, a collection, the river's, lake's and sea's fish, creatures,
# junk too, drawn in the realistic style of our fish"): every catch has its rarity (common, uncommon, rare, epic,
# legendary), what it is (fish, creature, junk), the size of its shadow in the water (tiny … huge: bigger is rarer more
# often, but any size can be anything) and where it sells ("fish": the fishmonger and the cooks; "": kept or sold off).
# id, name, price, colour, unlock, xp, water, rarity, kind, shadow, store
CATCH = [
    # the river
    ("ayu", "Ayu", 14, (0.62, 0.72, 0.70), 4, 4, "river", "common", "fish", "small", "fish"),
    ("ugui", "Japanese dace", 10, (0.58, 0.60, 0.52), 4, 3, "river", "common", "fish", "small", "fish"),
    ("oikawa", "Pale chub", 12, (0.62, 0.66, 0.74), 4, 3, "river", "common", "fish", "small", "fish"),
    ("dojo", "Loach", 11, (0.52, 0.44, 0.30), 4, 3, "river", "common", "fish", "tiny", "fish"),
    ("sawagani", "Freshwater crab", 16, (0.78, 0.40, 0.26), 4, 4, "river", "common", "creature", "tiny", "fish"),
    ("zori", "Lost straw sandal", 2, (0.74, 0.64, 0.40), 4, 1, "river", "common", "junk", "small", ""),
    ("driftwood", "Driftwood", 3, (0.62, 0.54, 0.42), 4, 1, "river", "common", "junk", "medium", ""),
    ("yamame", "Masu trout", 32, (0.60, 0.62, 0.50), 4, 6, "river", "uncommon", "fish", "medium", "fish"),
    ("kawamutsu", "Dark chub", 28, (0.40, 0.46, 0.38), 4, 5, "river", "uncommon", "fish", "medium", "fish"),
    ("tenagaebi", "River prawn", 30, (0.66, 0.58, 0.44), 4, 5, "river", "uncommon", "creature", "tiny", "fish"),
    ("kaeru", "Tree frog", 20, (0.46, 0.70, 0.30), 4, 4, "river", "uncommon", "creature", "tiny", ""),
    ("broken_kasa", "Broken umbrella", 4, (0.70, 0.30, 0.24), 4, 1, "river", "uncommon", "junk", "large", ""),
    ("iwana", "Whitespotted char", 65, (0.48, 0.52, 0.44), 8, 9, "river", "rare", "fish", "medium", "fish"),
    ("unagi", "Eel", 80, (0.30, 0.30, 0.24), 8, 10, "river", "rare", "fish", "large", "fish"),
    ("suppon", "Softshell turtle", 90, (0.48, 0.46, 0.34), 8, 10, "river", "rare", "creature", "large", "fish"),
    ("namazu", "Catfish", 140, (0.34, 0.32, 0.28), 10, 14, "river", "epic", "fish", "huge", "fish"),
    ("golden_ayu", "Golden ayu", 220, (0.96, 0.80, 0.34), 10, 18, "river", "epic", "fish", "small", "fish"),
    ("sanshouo", "Giant salamander", 420, (0.36, 0.30, 0.22), 14, 30, "river", "legendary", "creature", "huge", ""),
    ("koban", "Gold koban coin", 300, (0.96, 0.82, 0.36), 10, 20, "river", "legendary", "junk", "tiny", ""),
    # the lake
    ("shijimi", "Shijimi clams", 18, (0.36, 0.30, 0.26), 8, 5, "lake", "common", "creature", "tiny", "fish"),
    ("carp", "Carp", 24, (0.86, 0.56, 0.30), 8, 6, "lake", "common", "fish", "large", "fish"),
    ("funa", "Crucian carp", 14, (0.70, 0.62, 0.42), 8, 4, "lake", "common", "fish", "medium", "fish"),
    ("wakasagi", "Pond smelt", 12, (0.76, 0.80, 0.82), 8, 3, "lake", "common", "fish", "tiny", "fish"),
    ("moroko", "Gudgeon", 11, (0.66, 0.64, 0.56), 8, 3, "lake", "common", "fish", "tiny", "fish"),
    ("tanishi", "Pond snail", 9, (0.40, 0.38, 0.30), 8, 3, "lake", "common", "creature", "tiny", "fish"),
    ("old_geta", "Old wooden clog", 2, (0.58, 0.44, 0.30), 8, 1, "lake", "common", "junk", "small", ""),
    ("hasu", "Hasu chub", 30, (0.60, 0.66, 0.70), 8, 6, "lake", "uncommon", "fish", "medium", "fish"),
    ("biwa_goby", "Lake goby", 26, (0.56, 0.50, 0.40), 8, 5, "lake", "uncommon", "fish", "small", "fish"),
    ("ishigame", "Pond turtle", 38, (0.50, 0.48, 0.32), 8, 6, "lake", "uncommon", "creature", "medium", ""),
    ("lost_kanzashi", "Lost hairpin", 6, (0.86, 0.48, 0.52), 8, 1, "lake", "uncommon", "junk", "tiny", ""),
    ("nishikigoi", "Koi", 90, (0.96, 0.62, 0.40), 10, 11, "lake", "rare", "fish", "large", "fish"),
    ("ikechogai", "Pearl mussel", 75, (0.50, 0.44, 0.40), 10, 10, "lake", "rare", "creature", "small", "fish"),
    ("marimo", "Moss ball", 70, (0.36, 0.60, 0.30), 10, 9, "lake", "rare", "creature", "tiny", ""),
    ("broken_lantern", "Sunken lantern", 5, (0.84, 0.66, 0.40), 10, 1, "lake", "rare", "junk", "medium", ""),
    ("biwamasu", "Biwa trout", 170, (0.62, 0.64, 0.60), 12, 16, "lake", "epic", "fish", "large", "fish"),
    ("white_koi", "Snow-white koi", 260, (0.96, 0.96, 0.94), 12, 20, "lake", "epic", "fish", "large", "fish"),
    ("lake_namazu", "Lake lord catfish", 480, (0.28, 0.28, 0.24), 14, 32, "lake", "legendary", "fish", "huge", "fish"),
    ("pearl", "Lake pearl", 360, (0.94, 0.92, 0.90), 14, 24, "lake", "legendary", "junk", "tiny", ""),
    # the sea cove
    ("nori", "Nori", 20, (0.20, 0.30, 0.22), 12, 6, "sea", "common", "creature", "small", "fish"),
    ("aji", "Horse mackerel", 18, (0.62, 0.68, 0.62), 12, 5, "sea", "common", "fish", "small", "fish"),
    ("iwashi", "Sardine", 12, (0.56, 0.66, 0.76), 12, 4, "sea", "common", "fish", "tiny", "fish"),
    ("saba", "Mackerel", 22, (0.40, 0.56, 0.54), 12, 5, "sea", "common", "fish", "medium", "fish"),
    ("tako", "Octopus", 30, (0.80, 0.36, 0.34), 6, 6, "sea", "common", "creature", "medium", "fish"),
    ("kelp_tangle", "Tangle of kelp", 2, (0.30, 0.36, 0.22), 12, 1, "sea", "common", "junk", "medium", ""),
    ("tai", "Sea bream", 42, (0.94, 0.48, 0.44), 12, 9, "sea", "uncommon", "fish", "medium", "fish"),
    ("karei", "Flounder", 36, (0.62, 0.54, 0.40), 12, 7, "sea", "uncommon", "fish", "medium", "fish"),
    ("kasago", "Scorpionfish", 34, (0.78, 0.40, 0.30), 12, 7, "sea", "uncommon", "fish", "small", "fish"),
    ("ika", "Squid", 32, (0.92, 0.88, 0.84), 12, 6, "sea", "uncommon", "creature", "medium", "fish"),
    ("sazae", "Turban shell", 28, (0.52, 0.46, 0.36), 12, 6, "sea", "uncommon", "creature", "tiny", "fish"),
    ("ukidama", "Glass fishing float", 8, (0.46, 0.72, 0.66), 12, 2, "sea", "uncommon", "junk", "small", ""),
    ("hirame", "Halibut", 85, (0.58, 0.52, 0.38), 12, 11, "sea", "rare", "fish", "large", "fish"),
    ("fugu", "Pufferfish", 95, (0.76, 0.72, 0.56), 12, 12, "sea", "rare", "fish", "medium", "fish"),
    ("uni", "Sea urchin", 80, (0.30, 0.22, 0.30), 12, 10, "sea", "rare", "creature", "small", "fish"),
    ("awabi", "Abalone", 110, (0.56, 0.48, 0.42), 12, 12, "sea", "rare", "creature", "small", "fish"),
    ("old_anchor", "Old anchor", 12, (0.38, 0.36, 0.34), 12, 3, "sea", "rare", "junk", "huge", ""),
    ("buri", "Yellowtail", 160, (0.62, 0.66, 0.50), 14, 16, "sea", "epic", "fish", "large", "fish"),
    ("katsuo", "Skipjack tuna", 150, (0.38, 0.44, 0.56), 14, 15, "sea", "epic", "fish", "large", "fish"),
    ("kurumaebi", "Kuruma prawn", 130, (0.86, 0.52, 0.40), 14, 14, "sea", "epic", "creature", "small", "fish"),
    ("maguro", "Bluefin tuna", 500, (0.30, 0.36, 0.48), 16, 34, "sea", "legendary", "fish", "huge", "fish"),
    ("umigame", "Sea turtle", 440, (0.44, 0.50, 0.38), 16, 30, "sea", "legendary", "creature", "huge", ""),
    ("treasure_box", "Sunken treasure chest", 400, (0.56, 0.40, 0.24), 16, 28, "sea", "legendary", "junk", "large", ""),
]
# Orchard trees: id, name, fruit, sapling cost, unlock, first fruit s, regrow s, fruit each time, model
TREES = [
    # (D137, Hibi Town's fruit trees and bushes: a tree's first fruit 30 min after planting, then every 15; a bush's 20,
    # then every 10; a little more fruit a picking)
    ("ume", "Ume tree", "ume", 60, 2, 1800, 900, 4, "res://assets/models/world/tree_plum_a.glb"),
    ("persimmon", "Persimmon tree", "persimmon", 90, 3, 1800, 900, 4, "res://assets/models/world/tree_persimmon_a.glb"),
    ("mikan", "Mikan tree", "mikan", 110, 4, 1800, 900, 5, "res://assets/models/world/tree_mikan_a.glb"),
    ("yusura", "Yusura bush", "yusura", 50, 3, 1200, 600, 4, "res://assets/models/world/bush_yusura_a.glb"),
    ("kuwa", "Mulberry bush", "kuwa", 70, 5, 1200, 600, 4, "res://assets/models/world/bush_kuwa_a.glb"),
    # polish-03 #17 (the owner: "more tree and plant kinds: fruit trees, flowering trees, bushes, bamboo, banana, tea,
    # berry bushes, flowers… all data-driven")
    ("chestnut_tree", "Chestnut tree", "chestnut", 120, 4, 2100, 1050, 5, "res://assets/models/world/tree_chestnut_a.glb"),
    ("yuzu_tree", "Yuzu tree", "yuzu", 110, 3, 1800, 900, 4, "res://assets/models/world/tree_yuzu_a.glb"),
    ("peach_tree", "Peach tree", "momo", 130, 5, 1800, 900, 4, "res://assets/models/world/tree_peach_a.glb"),
    ("sakura_tree", "Sakura tree", "sakura_leaf", 100, 2, 1500, 750, 5, "res://assets/models/world/tree_sakura_a.glb"),
    ("tea_bush", "Tea bush", "tea_leaves", 60, 2, 1200, 600, 5, "res://assets/models/world/bush_tea_a.glb"),
    ("bamboo_grove", "Bamboo grove", "bamboo_shoot", 80, 2, 1500, 750, 4, "res://assets/models/world/nature_bamboo_a.glb"),
    ("banana_plant", "Banana plant", "banana", 120, 4, 1800, 900, 5, "res://assets/models/world/plant_banana_a.glb"),
    ("blueberry_bush", "Blueberry bush", "blueberry", 70, 4, 1200, 600, 5, "res://assets/models/world/bush_blueberry_a.glb"),
    ("kiku_bed", "Chrysanthemum bed", "kiku", 40, 2, 900, 450, 4, "res://assets/models/world/flowers_kiku_a.glb"),
    ("ajisai_bush", "Hydrangea bush", "ajisai", 60, 3, 1200, 600, 4, "res://assets/models/world/hydrangea_bush_a.glb"),
]
# polish-03 #18 (the owner: "after each harvest a plant randomly needs one care action: flowers water, fruit trees remove
# worms, bushes and tea prune, bamboo clear old shoots; add others per kind"): each plant's kind and its care
TREE_KIND = {"ume": ("fruit_tree", "worms"), "persimmon": ("fruit_tree", "worms"), "mikan": ("fruit_tree", "worms"),
             "yusura": ("bush", "prune"), "kuwa": ("bush", "prune"), "chestnut_tree": ("fruit_tree", "worms"),
             "yuzu_tree": ("fruit_tree", "worms"), "peach_tree": ("fruit_tree", "worms"),
             "sakura_tree": ("flowering_tree", "water"), "tea_bush": ("tea", "prune"), "bamboo_grove": ("bamboo", "clear_shoots"),
             "banana_plant": ("banana", "prune"), "blueberry_bush": ("bush", "prune"), "kiku_bed": ("flower", "water"),
             "ajisai_bush": ("flower", "water")}
TIME_SCALE = 0.5  # (D1175: the times below, halved when written)
# id, workshop, inputs, output, seconds, unlock[, stall]: a stall recipe (D253) has no workshop and names the town
# building type that cooks it; it is cooked at that stall, straight onto its shelf
RECIPES = [
    # D529, D531 (the owner: "these stores are like restaurants: their shelves hold the ingredients and they make the
    # goods as they are sold; the craft table crafts only materials"): made at their own stall
    ("wagasa", "", {"dyed_cloth": 1}, "wagasa", 60, 4, "umbrella"),
    ("janome", "", {"dyed_cloth": 2, "beeswax": 1}, "janome", 60, 6, "umbrella"),
    ("omamori", "", {"dyed_cloth": 1}, "omamori", 60, 8, "charm_shop"),
    ("ema", "", {"dye": 1}, "ema", 60, 8, "charm_shop"),
    ("omikuji", "", {"dye": 1}, "omikuji", 60, 9, "fortune"),
    ("daruma", "", {"dye": 2}, "daruma", 60, 9, "fortune"),
    ("kitsune_mask", "", {"dye": 1, "charcoal": 1}, "kitsune_mask", 60, 4, "masks"),
    ("hyottoko_mask", "", {"dye": 1, "wool": 1}, "hyottoko_mask", 60, 5, "masks"),
    ("kingyo_bowl", "", {"carp": 1, "charcoal": 2, "dye": 1}, "kingyo_bowl", 60, 8, "goldfish"),
    ("furin", "", {"charcoal": 2}, "furin", 60, 6, "goldfish"),
    ("chochin_lantern", "", {"cloth": 1, "candle": 1}, "chochin_lantern", 60, 6, "lantern_shop"),
    ("andon_lamp", "", {"cloth": 1, "candle": 1}, "andon_lamp", 60, 7, "lantern_shop"),
    ("yunomi", "", {"charcoal": 2}, "yunomi", 60, 7, "pottery"),
    ("donburi", "", {"charcoal": 1, "dye": 1}, "donburi", 60, 7, "pottery"),
    ("sake_bottle", "", {"rice": 5}, "sake_bottle", 60, 6, "sake"),
    ("umeshu", "", {"ume": 4, "rice": 2}, "umeshu", 60, 7, "sake"),
    ("izakaya_sake", "", {"rice": 5}, "sake_bottle", 60, 7, "izakaya"),
    ("izakaya_umeshu", "", {"ume": 4, "rice": 2}, "umeshu", 60, 7, "izakaya"),
    ("uchiwa", "", {"dyed_cloth": 1}, "uchiwa", 60, 5, "fans_kites"),
    ("kite", "", {"cloth": 1}, "kite", 60, 5, "fans_kites"),
    ("mochi", "sweets_kitchen", {"rice": 3}, "mochi", 60, 1),
    ("green_tea", "tea_roaster", {"tea_leaves": 2}, "green_tea", 90, 2),
    ("matcha", "tea_roaster", {"tea_leaves": 4}, "matcha", 240, 4),
    ("tofu", "tofu_press", {"soybeans": 3}, "tofu", 150, 2),
    ("senbei", "sweets_kitchen", {"rice": 3, "soybeans": 1}, "senbei", 150, 4),
    ("hojicha", "tea_roaster", {"tea_leaves": 3}, "hojicha", 180, 5),
    ("imo_yokan", "sweets_kitchen", {"sweet_potato": 2, "anko": 1}, "imo_yokan", 210, 5),
    ("aburaage", "tofu_press", {"soybeans": 3, "sesame": 1}, "aburaage", 200, 6),
    ("sesame_tea", "tea_roaster", {"sesame": 2, "wheat": 2}, "sesame_tea", 270, 8),
    ("ichigo_daifuku", "sweets_kitchen", {"strawberry": 2, "mochi": 1, "anko": 1}, "ichigo_daifuku", 300, 9),
    ("cow_feed", "feed_mill", {"cabbage": 2, "daikon": 1}, "cow_feed", 120, 4),
    ("iburigakko", "smokehouse", {"daikon": 4}, "iburigakko", 240, 9),
    ("kunsei_tamago", "smokehouse", {"egg": 3}, "kunsei_tamago", 240, 9),
    ("smoked_ayu", "smokehouse", {"ayu": 3}, "smoked_ayu", 300, 9),
    ("smoked_carp", "smokehouse", {"carp": 2}, "smoked_carp", 300, 9),   # (the animals lay and give by themselves: D97)
    ("purin", "sweets_kitchen", {"milk": 1, "egg": 2}, "purin", 180, 4),
    ("matcha_latte", "tea_roaster", {"tea_leaves": 2, "milk": 1}, "matcha_latte", 200, 4),
    ("castella", "sweets_kitchen", {"egg": 2, "wheat": 2}, "castella", 240, 5),
    # D253: the farm's new ingredients
    ("miso", "tofu_press", {"soybeans": 3, "rice": 1}, "miso", 200, 3),
    ("soy_sauce", "tofu_press", {"soybeans": 2, "wheat": 1}, "soy_sauce", 220, 4),
    ("anko", "sweets_kitchen", {"azuki": 2}, "anko", 120, 3),
    ("noodle_dough", "sweets_kitchen", {"wheat": 2}, "noodle_dough", 90, 4),
    ("umeboshi", "smokehouse", {"ume": 3}, "umeboshi", 240, 9),
    ("dashi", "smokehouse", {"nori": 1, "smoked_ayu": 1}, "dashi", 240, 12),
    # D253: cooked at the stalls (short: a stall cooks while it sells)
    ("dango", "", {"rice": 2, "anko": 1}, "dango", 40, 3, "dango_cafe"),
    ("taiyaki", "", {"wheat": 2, "anko": 1}, "taiyaki", 60, 4, "taiyaki_stall"),
    ("onigiri", "", {"rice": 2, "nori": 1}, "onigiri", 30, 5, "sushi"),
    ("tamagoyaki", "", {"egg": 3}, "tamagoyaki", 40, 5, "sushi"),
    ("inari", "", {"aburaage": 1, "rice": 2}, "inari", 50, 6, "sushi"),
    ("ayu_zushi", "", {"ayu": 2, "rice": 2}, "ayu_zushi", 60, 6, "sushi"),
    ("tai_nigiri", "", {"tai": 1, "rice": 2}, "tai_nigiri", 60, 12, "sushi"),
    ("norimaki", "", {"nori": 1, "rice": 2, "daikon": 1}, "norimaki", 50, 12, "sushi"),
    ("yaki_onigiri", "", {"rice": 2, "soy_sauce": 1}, "yaki_onigiri", 30, 2, "yakitori"),
    ("grilled_ayu", "", {"ayu": 2}, "grilled_ayu", 45, 4, "yakitori"),
    ("carp_kabayaki", "", {"carp": 1, "soy_sauce": 1}, "carp_kabayaki", 60, 8, "yakitori"),
    ("tai_shioyaki", "", {"tai": 1}, "tai_shioyaki", 60, 12, "yakitori"),
    ("udon", "", {"noodle_dough": 1, "soy_sauce": 1}, "udon", 45, 4, "noodle"),
    ("tsukimi_udon", "", {"noodle_dough": 1, "egg": 2}, "tsukimi_udon", 50, 5, "noodle"),
    ("kitsune_udon", "", {"noodle_dough": 1, "aburaage": 1}, "kitsune_udon", 60, 6, "noodle"),
    ("houtou", "", {"noodle_dough": 1, "kabocha": 1, "miso": 1}, "houtou", 60, 7, "noodle"),
    ("clam_soup", "", {"shijimi": 2, "miso": 1}, "clam_soup", 45, 8, "noodle"),
    ("takoyaki", "", {"wheat": 1, "egg": 1, "tako": 1}, "takoyaki", 45, 6, "takoyaki"),
    ("oden", "", {"daikon": 2, "egg": 1, "tofu": 1}, "oden", 60, 3, "oden"),
    ("gyoza", "", {"noodle_dough": 1, "cabbage": 2}, "gyoza", 45, 5, "gyoza"),
    ("okonomiyaki", "", {"wheat": 2, "cabbage": 2, "egg": 1}, "okonomiyaki", 50, 6, "okonomiyaki"),
    ("tempura", "", {"wheat": 1, "egg": 1, "sweet_potato": 1, "kabocha": 1}, "tempura", 60, 7, "tempura"),
    ("kakigori", "", {"mikan": 2}, "kakigori", 20, 4, "kakigori"),
    # polish-03 #19: the feed mill's feed for every new animal (bees take chrysanthemums straight from the farm)
    ("duck_feed", "feed_mill", {"rice": 2, "soybeans": 1}, "duck_feed", 90, 3),
    ("goat_feed", "feed_mill", {"cabbage": 2, "wheat": 1}, "goat_feed", 120, 5),
    ("sheep_feed", "feed_mill", {"wheat": 2, "napa_cabbage": 1}, "sheep_feed", 120, 6),
    ("rabbit_feed", "feed_mill", {"daikon": 1, "cabbage": 1}, "rabbit_feed", 90, 4),
    # polish-03 #20: the farm factories (farm goods, not market cooking)
    ("jam", "jam_kitchen", {"kuwa": 2, "blueberry": 2}, "jam", 240, 4),
    ("marmalade", "jam_kitchen", {"mikan": 3, "yuzu": 1}, "marmalade", 270, 4),
    ("honey", "honey_press", {"honeycomb": 2}, "honey", 180, 4),
    ("beeswax", "honey_press", {"honeycomb": 3}, "beeswax", 210, 4),
    ("candle", "candle_workshop", {"beeswax": 2}, "candle", 240, 5),
    ("tsukemono", "pickle_house", {"daikon": 2, "cucumber": 2}, "tsukemono", 300, 3),
    ("soap", "soap_workshop", {"goat_milk": 2, "honey": 1}, "soap", 300, 6),
    ("dye", "dye_house", {"ajisai": 3}, "dye", 240, 6),
    ("cloth", "loom", {"wool": 3}, "cloth", 360, 6),
    ("dyed_cloth", "loom", {"cloth": 1, "dye": 1}, "dyed_cloth", 300, 7),
    ("charcoal", "charcoal_kiln", {"wood": 4}, "charcoal", 300, 5),
    # polish-03 #21: the craft table: tools, building materials and small decorations from materials
    ("plank", "craft_table", {"wood": 2}, "plank", 60, 2),
    ("rope", "craft_table", {"bamboo": 2}, "rope", 60, 2),
    ("nail", "craft_table", {"iron_ore": 1}, "nail", 60, 3),
    ("tool_saw", "craft_table", {"plank": 1, "iron_ore": 1}, "tool_saw", 120, 2),
    ("tool_pickaxe", "craft_table", {"wood": 1, "iron_ore": 2}, "tool_pickaxe", 120, 3),
    ("tool_sickle", "craft_table", {"wood": 1, "iron_ore": 1}, "tool_sickle", 90, 2),
    ("tool_shovel", "craft_table", {"wood": 1, "iron_ore": 1}, "tool_shovel", 90, 3),
    ("tool_basket", "craft_table", {"bamboo": 3}, "tool_basket", 60, 2),
    ("tool_trap", "craft_table", {"bamboo": 2, "rope": 1}, "tool_trap", 120, 3),
    ("craft_bench", "craft_table", {"plank": 3, "nail": 1}, "decor:res://assets/models/world/bench_wood_a.glb", 180, 2),
    ("craft_lantern", "craft_table", {"wood": 2, "candle": 1}, "decor:res://assets/models/world/town_lantern_post.glb", 180, 5),
    ("ebi_gyoza", "", {"noodle_dough": 1, "kurumaebi": 1, "napa_cabbage": 1}, "ebi_gyoza", 50, 7, "gyoza"),  # D1045
    ("harumaki", "", {"noodle_dough": 1, "purple_carrot": 1, "cabbage": 1}, "harumaki", 45, 6, "gyoza"),  # D1045
    ("ichigo_kakigori", "", {"strawberry": 2}, "ichigo_kakigori", 25, 8, "kakigori"),  # D1045
    ("uji_kintoki", "", {"tea_leaves": 1, "azuki": 1, "milk": 1}, "uji_kintoki", 25, 5, "kakigori"),  # D1045
    ("furofuki_daikon", "", {"daikon": 2, "miso": 1}, "furofuki_daikon", 50, 4, "oden"),  # D1045
    ("mitarashi_dango", "", {"rice": 2, "soy_sauce": 1}, "mitarashi_dango", 40, 4, "dango_cafe"),  # D1105
    ("goma_dango", "", {"rice": 2, "sesame": 2}, "goma_dango", 45, 6, "dango_cafe"),  # D1105
    ("custard_taiyaki", "", {"wheat": 2, "egg": 2, "milk": 1}, "custard_taiyaki", 60, 5, "taiyaki_stall"),  # D1105
    ("matcha_taiyaki", "", {"wheat": 2, "anko": 1, "matcha": 1}, "matcha_taiyaki", 70, 7, "taiyaki_stall"),  # D1105
    ("mochi_kinchaku", "", {"aburaage": 1, "rice": 2}, "mochi_kinchaku", 50, 5, "oden"),  # D1045
    ("hiroshimayaki", "", {"wheat": 1, "cabbage": 2, "noodle_dough": 1, "egg": 1}, "hiroshimayaki", 55, 7, "okonomiyaki"),  # D1045
    ("monjayaki", "", {"wheat": 1, "cabbage": 1, "ika": 1}, "monjayaki", 45, 8, "okonomiyaki"),  # D1045
    ("ikayaki", "", {"ika": 1, "soy_sauce": 1}, "ikayaki", 40, 6, "takoyaki"),  # D1045
    ("akashiyaki", "", {"egg": 2, "tako": 1, "dashi": 1}, "akashiyaki", 50, 8, "takoyaki"),  # D1045
    ("ebi_tempura", "", {"kurumaebi": 1, "wheat": 1, "egg": 1}, "ebi_tempura", 55, 8, "tempura"),  # D1045
    ("kakiage", "", {"wheat": 1, "egg": 1, "eggplant": 1, "purple_carrot": 1}, "kakiage", 55, 7, "tempura"),  # D1045
    ("hamaya", "", {"bamboo": 2, "dye": 1}, "hamaya", 60, 9, "charm_shop"),  # D1045
    ("sensu", "", {"bamboo": 2, "dyed_cloth": 1}, "sensu", 60, 6, "fans_kites"),  # D1045
    ("maneki_neko", "", {"clay": 2, "dye": 1}, "maneki_neko", 60, 10, "fortune"),  # D1045
    ("yoyo_balloon", "", {"dye": 1, "rope": 1}, "yoyo_balloon", 60, 6, "goldfish"),  # D1045
    ("toro_nagashi", "", {"cloth": 1, "candle": 1, "wood": 2}, "toro_nagashi", 60, 8, "lantern_shop"),  # D1045
    ("oni_mask", "", {"dye": 2, "wool": 1}, "oni_mask", 60, 6, "masks"),  # D1045
    ("tokkuri", "", {"clay": 2, "charcoal": 1}, "tokkuri", 60, 8, "pottery"),  # D1045
    ("yuzushu", "", {"yuzu": 3, "rice": 2}, "yuzushu", 60, 8, "sake"),  # D1045
    ("izakaya_yuzushu", "", {"yuzu": 3, "rice": 2}, "yuzushu", 60, 8, "izakaya"),  # D1045
    ("higasa", "", {"dyed_cloth": 1, "bamboo": 2}, "higasa", 60, 7, "umbrella"),  # D1045
]


OUT_COUNT = {"cow_feed": 3, "nail": 3, "duck_feed": 3, "goat_feed": 3, "sheep_feed": 3, "rabbit_feed": 3}  # (the mill grinds a few at a time)


def write(path, script, cls, fields):
    lines = [f'[gd_resource type="Resource" script_class="{cls}" load_steps=2 format=3]', "",
             f'[ext_resource type="Script" path="{script}" id="1_s"]', "", "[resource]", 'script = ExtResource("1_s")']
    lines += [f"{k} = {v}" for k, v in fields.items()]
    open(path, "w").write("\n".join(lines) + "\n")


def main():
    os.makedirs("data/items", exist_ok=True)
    os.makedirs("data/recipes", exist_ok=True)
    # D1175 (the owner: "making goods takes too long, shops run out: reduce the time of making, trees, animals…"): every
    # time written at TIME_SCALE of the numbers below (recipes at least 10 s, crops 20 s, trees 300 / 180 s)
    ts = lambda v, least: max(least, int(round(v * TIME_SCALE)))
    col = lambda c: f"Color({c[0]}, {c[1]}, {c[2]}, 1)"
    for cid, name, price, c, grow, seed, harvest, paddy, unlock, xp, store in CROPS:
        fields = {"id": f'&"{cid}"', "display_name": f'"{name}"', "kind": 0, "price": price, "colour": col(c), "grow_seconds": ts(grow, 20),
                  "seed_cost": seed, "harvest": harvest, "paddy": "true" if paddy else "false", "unlock_level": unlock, "xp": xp,
                  "store": f'&"{store}"'}
        if cid in SEASON:
            fields["season"] = f'&"{SEASON[cid]}"'
        if cid in RARE:
            fields["rare"] = "true"
        write(f"data/items/{cid}.tres", "res://src/features/economy/item_data.gd", "ItemData", fields)
    for pid, name, price, c, xp, store in PRODUCTS:
        write(f"data/items/{pid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{pid}"', "display_name": f'"{name}"', "kind": 1, "price": price, "colour": col(c), "xp": xp,
               "store": f'&"{store}"'})
    for pid, name, price, c, xp, store in IMPORTS:
        write(f"data/items/{pid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{pid}"', "display_name": f'"{name}"', "kind": 1, "price": price, "colour": col(c), "xp": xp,
               "store": f'&"{store}"'})
    for fid, name, price, c, unlock, xp, store in FRUITS:
        write(f"data/items/{fid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{fid}"', "display_name": f'"{name}"', "kind": 2, "price": price, "colour": col(c), "unlock_level": unlock,
               "xp": xp, "store": f'&"{store}"'})
    for mid, name, price, c in MATERIALS:
        write(f"data/items/{mid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{mid}"', "display_name": f'"{name}"', "kind": 3, "price": price, "colour": col(c), "xp": 1, "store": '&""'})
    for cid, name, price, c, unlock, xp, water, rarity, ckind, shadow, store in CATCH:
        write(f"data/items/{cid}.tres", "res://src/features/economy/item_data.gd", "ItemData",
              {"id": f'&"{cid}"', "display_name": f'"{name}"', "kind": 4, "price": price, "colour": col(c), "unlock_level": unlock,
               "xp": xp, "store": f'&"{store}"', "water": f'&"{water}"', "rarity": f'&"{rarity}"', "catch_kind": f'&"{ckind}"',
               "shadow": f'&"{shadow}"'})
    os.makedirs("data/orchard", exist_ok=True)
    TREE_ALSO = {"bamboo_grove": ("bamboo", 2)}  # (D583: the grove gives bamboo canes too)
    for tid, name, fruit, cost, unlock, first, regrow, n, model in TREES:
        kind, care = TREE_KIND[tid]
        write(f"data/orchard/{tid}.tres", "res://src/features/orchard/tree_data.gd", "TreeData",
              {"id": f'&"{tid}"', "display_name": f'"{name}"', "fruit": f'&"{fruit}"', "sapling_cost": cost, "unlock_level": unlock,
               "first_seconds": ts(first, 300), "regrow_seconds": ts(regrow, 180), "fruit_count": n, "model": f'"{model}"',
               "kind": f'"{kind}"', "care": f'&"{care}"', **({"also": f'&"{TREE_ALSO[tid][0]}"', "also_count": TREE_ALSO[tid][1]} if tid in TREE_ALSO else {})})
    for f in os.listdir("data/recipes"):  # (recipes taken out, D253, go)
        if f.endswith(".tres"):
            os.remove(os.path.join("data/recipes", f))
    for rec in RECIPES:
        rid, ws, inputs, out, secs, unlock = rec[:6]  # (an output "decor:<model>" or a tool id: the craft table, polish-03 #21)
        ins = "{" + ", ".join(f'"{k}": {v}' for k, v in inputs.items()) + "}"
        fields = {"id": f'&"{rid}"', "workshop": f'&"{ws}"', "inputs": ins, "output": f'&"{out}"', "seconds": ts(secs, 10), "unlock_level": unlock,
                  "output_count": OUT_COUNT.get(rid, 1)}
        if len(rec) > 6:
            fields["stall"] = f'&"{rec[6]}"'
        write(f"data/recipes/{rid}.tres", "res://src/features/economy/recipe_data.gd", "RecipeData", fields)
    print(len(CROPS) + len(PRODUCTS), "items,", len(RECIPES), "recipes")


main()
