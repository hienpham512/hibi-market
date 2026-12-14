"""Writes data/guides/<id>.tres (D267, first-time guides). Run: python3 tools/data/guides_data.py"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "data", "guides")

# id: (icon, title, [lines])
GUIDES = {
    "farm_plots": ("hoe", "Your fields", [
        "Click bare soil: the hoe tills it.",
        "Click tilled soil: choose a seed to plant.",
        "Click a growing crop to see how long it has left; click a ripe one to harvest with the sickle.",
        "With the hoe or sickle in hand, move over more plots to keep going. Right-click puts it away.",
    ]),
    "lost_item": ("lost_fan", "Something lost", [
        "Someone in town dropped this. Picking it up keeps it safe.",
        "Take it to the guard post and return it: its owner thanks you with a heart and a little money.",
    ]),
    "guard_post": ("guard", "The guard post", [
        "Lost things are returned here.",
        "Each thing you picked up has its own Return (or Return all): its owner's heart, coins and sometimes a tip.",
    ]),
    "pharmacy": ("herbs", "The pharmacy", [
        "Midori-sensei asks for herbs and goods for her remedies now and then.",
        "Deliver them before the time runs out for coins and her friendship. Her story opens as hearts grow.",
    ]),
    "fisherman": ("ayu", "A fisherman", [
        "The fishermen sell part of their catch each day.",
        "Buy fish here for the dishes that need them; their catch changes through the day.",
    ]),
    "ship": ("ship", "Ships at the harbour", [
        "Cargo and trader ships come and go on a schedule.",
        "While one is in port, fill its crates or trade with it. You get a notice 5 minutes before it leaves.",
    ]),
    "land_office": ("map", "The land office", [
        "Ishida keeps the town's land: tap a plot on the map.",
        "Rent land by the day to build on it now, or buy it to keep it. Rent is paid at the end of each day.",
    ]),
    "land_board": ("shop", "Land for sale", [
        "This board sells more land next to your fields.",
        "Buy the next plots here. Once the fenced land is all yours, you can place new plots anywhere on the farm.",
    ]),
    "farmhouse": ("home", "Your farmhouse", [
        "The whole house is open: drag, or press Q and E, to look all round it.",
        "Tap a glowing ring in any room to place furniture there. Furnished rooms count toward achievements.",
    ]),
    "workshop": ("star", "A workshop", [
        "Choose a recipe and Make: it takes its ingredients from the storehouse.",
        "Each Make starts at once and runs beside the others, as many as the workshop has places.",
        "Collect what is done. Upgrade the workshop for more places and faster making.",
    ]),
    "stall_cook": ("build", "Cooking at a stall", [
        "Food stalls cook their own dishes from your ingredients.",
        "Choose how many portions and Cook: when they are done they go straight onto the shelf.",
    ]),
    "stall": ("shop", "Your stall", [
        "Put goods on the shelf: customers line up and buy one at a time.",
        "The bar over the stall shows the sale in progress. A long line means people leave: upgrade the stall or open another.",
    ]),
    "farm_store": ("seed_bag", "Tama's farm store", [
        "Seeds, saplings, farming items, animals and decorations.",
        "Buying seeds puts them in hand: click a tilled plot to plant.",
    ]),
    "forest": ("wood", "The Forest", [
        "Wood, stone, bamboo, herbs and mushrooms grow back here a while after you gather them.",
        "Every tree, stone and plant here can be cleared with its tool; the forest store by the way in sells them.",
    ]),
    "tool_shop": ("cleaning_tool", "Iwao's tool shop", [
        "Tools are bought once and kept: the cleaning tool clears trees, the net catches beetles.",
    ]),
    "storehouse": ("storehouse", "The storehouse", [
        "Everything you harvest and make waits here. It has no limit.",
    ]),
    "orders": ("orders", "Requests and orders", [
        "Neighbours ask for goods, and the merchant boat brings orders.",
        "Fill them for coins, hearts and tips. This window stays open while you work through them.",
    ]),
    "customer_card": ("person", "A customer's card", [
        "Everyone in town has a card and a story.",
        "Friendship grows as you serve them and fill their wishes; new chapters of their story open with it.",
    ]),
    "notifications": ("bell", "Notifications", [
        "News from the farm and the market collects here.",
        "Choose which kinds you want in the settings, or turn on Do not disturb.",
    ]),
    "achievements": ("medal", "Achievements", [
        "Sixty achievements on seven pages, each with its progress.",
        "Every one earned gives experience and kokorozuke.",
    ]),
    "news": ("news", "Town news", [
        "Today's weather and what it calls for, the season's festival, the season's crops and the ships' times.",
    ]),
    "build_market": ("build", "Building the market", [
        "Choose a piece and place it on the grid: green fits, red does not.",
        "Shops need a path in front of them. R turns a piece; Esc puts it back.",
    ]),
    "build_farm": ("build", "Decorating the farm", [
        "Pick up anything on the farm and move it, or place something new.",
        "R turns it 15° (with Shift, 1°).",
    ]),
    "first_level": ("star", "A new level", [
        "Each town level opens new crops, recipes, buildings and decorations.",
        "Each level also gives a skill point: press K (or Your town, Skills) and learn a skill.",  # (D608)
        "The level card shows what is new: look for them in the stores and in build mode.",
    ]),
    "night": ("kitsunebi", "Night at the market", [
        "After dusk, spirits come to shop. They pay well and tip more often.",
        "Keep the shelves full and the lanterns lit.",
    ]),
    "animals": ("egg", "Farm animals", [
        "Click an animal to feed it; when it is ready, click again to collect.",
        "With feed or the basket in hand, move over the animals to do them all.",
    ]),
}


def q(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".tres"):
            os.remove(os.path.join(OUT, f))
    for i, (gid, (icon, title, text)) in enumerate(GUIDES.items()):
        with open(os.path.join(OUT, gid + ".tres"), "w", encoding="utf-8") as f:
            f.write(f'''[gd_resource type="Resource" script_class="GuideData" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/guides/guide_data.gd" id="1_g"]

[resource]
script = ExtResource("1_g")
id = &"{gid}"
icon = "{icon}"
title = "{q(title)}"
text = "{q(chr(10).join(text))}"
''')
    print(len(GUIDES), "guides")


if __name__ == "__main__":
    main()
