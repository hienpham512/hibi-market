#!/usr/bin/env python3
"""Writes data/market/market_base.tres: the market's empty map (D75, game-flow.md section 9): no buildings, no pieces,
no walk network; the player builds everything on the grid (MarketGrid), the story's ruins and the old road are
placed by the game into a new save (MarketWorld.STARTING). The land itself is tools/data/market_town.py.

  python3 tools/data/market_map.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
text = '''[gd_resource type="Resource" script_class="PlaceLayout" load_steps=2 format=3]

[ext_resource type="Script" path="res://src/features/places/place_layout.gd" id="s_layout"]

[resource]
script = ExtResource("s_layout")
street = Rect2(-60, -28, 30, 2)
walk_z = -27.0
gate_point = Vector3(-63.0, 0, -27.0)
camera_start = Vector3(-22.0, 0, -22.0)
'''
open(os.path.join(ROOT, "data/market/market_base.tres"), "w").write(text)
print("the market's empty map")
