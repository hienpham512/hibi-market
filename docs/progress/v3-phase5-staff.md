# Game flow v3 phase 5: staff (D90)

Branch `feature/v3-phase5-staff` (from `feature/v3-phase4b-orchard-gathering`).

- StaffData + data/staff (21) via tools/data/staff_data.py; portraits for 12 more of the cast.
- GameState: staff, field_last, staff_bonus, storehouse_room, sellers_at, wages.
- MarketRules: hire_staff, assign_staff, let_go, pay_wages; work "by" staff teaches them (_credit); sellers' orders
  (take_order by, outside the player's slots, Common/Uncommon only).
- GamePlay: _staff_work (sellers, field hands, orchard, animals, workshops, gathering, errands), the Staff window,
  sellers beside their counters, wages at the day's close.
- Tests: tests/unit/test_staff.gd (3). Demo: `--staff-demo=<dir> --new-game`; docs/screenshots/staff/.
