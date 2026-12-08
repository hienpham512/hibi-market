# Game flow v3 phase 4b: the orchard, the gathering edge, the storehouse's room (D89)

Branch `feature/v3-phase4b-orchard-gathering` (from `feature/art-icons-lists`).

- Data: tools/data/economy_data.py (FRUITS, MATERIALS, TREES → data/items, data/orchard); TreeData.
- Layout: ORCHARD and GATHER pieces (tools/data/farm_base_layout.py); models orchard_plot_a, tree_mikan_a
  (tools/blender/soft_trees.py); item models (tools/blender/item_icons.py) and their full art.
- Rules: buy_sapling, plant_tree, pick_fruit, gather, upgrade_storehouse; storehouse capacity on harvest, collect.
- GamePlay: orchard bubble, saplings in hand, trees on the plots, gathering, the store's Trees tab, the storehouse's
  Make it bigger tab.
- Tests: tests/unit/test_orchard.gd (3). Demo: `--orchard-demo=<dir> --new-game`; docs/screenshots/orchard/.
