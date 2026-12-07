#!/usr/bin/env python3
"""Writes data/friends/<cast id>.tres (FriendStory): what the regulars say at 3, 6 and 10 hearts (their stories in
docs/cast.md). Run again after editing.

  python3 tools/data/friends_data.py
"""
import os

STORIES = {
    "c04_fumi": ["Your grandmother made the best mochi in town. You have her hands.",
                 "She used to say the lake remembers every lantern ever lit.",
                 "Here, her recipe book. It belongs with you now."],
    "c05_genzo": ["This tea... my late wife made it just like this.",
                  "I still have her tea bowl. I bring it every morning, to drink here.",
                  "I want you to keep her bowl. She would have liked you very much."],
    "c08_tetsu": ["Did I ever tell you about the lure I lost? The biggest carp in the lake took it.",
                  "Forty years I've looked for that lure. The lake keeps its secrets.",
                  "Your helpers found it in the reeds? My lucky lure! Come fishing with me, friend."],
    "c17_kotaro": ["Your sweets give me strength! My first tournament is coming.",
                   "I lost a bout today... but your food cheered me up.",
                   "I won! My very first tournament! I couldn't have done it without your cooking."],
    "c18_nao": ["I wrote a haiku about your market. Shall I read it to you one day?",
                "Lanterns on water / the old town wakes up again / tea steam in moonlight",
                "My last poem is for the moon. And this one, for you."],
    "c19_midori": ["Your sign had a mistake. I fixed it for you. You're welcome.",
                   "A letter came from one of my students, forty years later. Imagine!",
                   "She is coming to visit. I'll bring her to your market first of all."],
    "c23_asa": ["Papa is sick, so I do the shopping. Your vegetables make his soup better.",
                "Papa sat up today! He asked where the good daikon comes from.",
                "Papa is well again! He wants to thank you himself. We'll come together tomorrow."],
    "c24_yoshi": ["Shh... don't tell anyone I'm here. I just like your market.",
                  "My family wants me to become a lord. I'd rather sell dango.",
                  "I told my father the truth today. I'm choosing my own path. Thank you."],
}


def q(s):
    return s.replace('"', '\\"')


def main():
    os.makedirs("data/friends", exist_ok=True)
    for cid, lines in STORIES.items():
        arr = ", ".join(f'"{q(x)}"' for x in lines)
        open(f"data/friends/{cid}.tres", "w").write(f'''[gd_resource type="Resource" script_class="FriendStory" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/story/friend_story.gd" id="1_f"]

[resource]
script = ExtResource("1_f")
id = &"{cid}"
lines = PackedStringArray({arr})
''')
    print(len(STORIES), "friend stories")


main()
