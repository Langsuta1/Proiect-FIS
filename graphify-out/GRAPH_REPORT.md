# Graph Report - Proiect-FIS  (2026-12-11)

## Corpus Check
- 391 files · ~68,678 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 744 file(s) not represented in the graph (top: .import 166, .ctex 155, .md5 155)
- WARNING: 744 of 1135 files seen (66%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 538 nodes · 1292 edges · 13 communities (11 shown, 2 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 31 edges (avg confidence: 0.94)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- GameManager & Main Menu
- Godot Scenes, Patchers & Level Props
- World Map UI & Biome Rendering
- Player Controller, Movement & Hazards
- Drones, Mini-Crawlers & Combat Projectiles
- Loot Crates, Corpse Pickups & Drops
- Python Sprite & Asset Generators
- Crusher Boss AI
- HUD & Inventory UI
- Pause & Settings Menu
- HTML5 Canvas Prototype
- The Heap Level Controller
- Air Jump Visual Effect

## God Nodes (most connected - your core abstractions)
1. `Player (player.gd)` - 79 edges
2. `WorldMapUI (world_map.gd)` - 67 edges
3. `BossCrusher (boss_crusher.gd)` - 49 edges
4. `PauseMenuUI (pause_menu.gd)` - 35 edges
5. `_physics_process()` - 30 edges
6. `scrapborn_demo.html (HTML5 Canvas Prototype)` - 24 edges
7. `EnemyDrone (enemy_drone.gd)` - 21 edges
8. `level_heap.tscn (Scene)` - 20 edges
9. `_physics_process()` - 19 edges
10. `LootCrate (loot_crate.gd)` - 18 edges

## Surprising Connections (you probably didn't know these)
- `scrapborn_demo.html (HTML5 Canvas Prototype)` --semantically_similar_to--> `Player (player.gd)`  [INFERRED] [semantically similar]
  scrapborn_demo.html → godot_project/scripts/player.gd
- `scrapborn-(4.0)/README.md (Godot 4 Guide & Controls)` --references--> `BossCrusher (boss_crusher.gd)`  [EXTRACTED]
  scrapborn-(4.0)/README.md → godot_project/scripts/boss_crusher.gd
- `scrapborn-(4.0)/README.md (Godot 4 Guide & Controls)` --references--> `EnemyDrone (enemy_drone.gd)`  [EXTRACTED]
  scrapborn-(4.0)/README.md → godot_project/scripts/enemy_drone.gd
- `scrapborn-(4.0)/README.md (Godot 4 Guide & Controls)` --references--> `Player (player.gd)`  [EXTRACTED]
  scrapborn-(4.0)/README.md → godot_project/scripts/player.gd
- `scrapborn-(4.0)/README.md (Godot 4 Guide & Controls)` --semantically_similar_to--> `godot_project/README.md (Godot 4 Guide & Controls)`  [EXTRACTED] [semantically similar]
  scrapborn-(4.0)/README.md → godot_project/README.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **SCRAPBORN Core Godot Runtime & Scene Flow** — godot_project_project_godot, godot_project_scenes_main_menu, godot_project_scripts_main_menu, godot_project_scenes_main, godot_project_scenes_level_heap, godot_project_scenes_main_the_heap, godot_project_scenes_the_heap, godot_project_scripts_the_heap_controller, godot_project_autoload_game_manager [EXTRACTED 1.00]
- **Combat, Projectiles, Enemies & Crusher Boss** — godot_project_scripts_player, godot_project_scripts_projectile_laser, godot_project_scripts_projectile_flame, godot_project_scripts_projectile_grenade, godot_project_scripts_grenade_explosion_fx, godot_project_scripts_enemy_crawler, godot_project_scripts_enemy_mini_crawler, godot_project_scripts_enemy_drone, godot_project_scenes_enemy_drone_zigzag, godot_project_scripts_enemy_laser, godot_project_scripts_boss_crusher, godot_project_scripts_scrap_barricade [EXTRACTED 1.00]
- **HUD, World Map, Inventory, Pause Menu & Save Slots** — godot_project_autoload_game_manager, godot_project_scripts_hud, godot_project_scenes_world_map, godot_project_scripts_world_map, godot_project_scripts_inventory_slot_ui, godot_project_scripts_inventory_dimmer, godot_project_scripts_pause_menu, godot_project_scripts_main_menu, godot_project_scripts_dropped_item [EXTRACTED 1.00]
- **The Heap Progression, Pickups & Interactive Zones** — godot_project_scenes_the_heap, godot_project_scripts_the_heap_controller, godot_project_scripts_loot_crate, godot_project_scripts_corpse_pickup, godot_project_scripts_climbable_wall, godot_project_scripts_tutorial_trigger, godot_project_scripts_world_map, godot_project_scripts_player [EXTRACTED 1.00]

## Communities (13 total, 2 thin omitted)

### Community 0 - "GameManager & Main Menu"
Cohesion: 0.07
Nodes (64): _add_action(), _add_mouse_action(), apply_difficulty_and_reset_level(), signal bandage_used, clear_inventory_checkpoint(), clear_slot_item(), cycle_active_grenade(), delete_save_slot() (+56 more)

### Community 1 - "Godot Scenes, Patchers & Level Props"
Cohesion: 0.08
Nodes (27): write_both(), write_both(), write_both(), project.godot (SCRAPBORN Config), godot_project/README.md (Godot 4 Guide & Controls), boss_crusher.tscn (Scene), enemy_crawler.tscn (Scene), enemy_drone.tscn (Scene) (+19 more)

### Community 2 - "World Map UI & Biome Rendering"
Cohesion: 0.08
Nodes (60): WorldMapUI (world_map.gd), _add_checklist_row(), _add_heap_subzone_row(), _add_info_line(), _append_left_arc(), _append_right_arc(), _build_all_biome_details(), _build_corrupted_pattern() (+52 more)

### Community 3 - "Player Controller, Movement & Hazards"
Cohesion: 0.08
Nodes (43): consume_ep(), damage_shield(), pause_ep_regen(), signal player_energy_changed, signal player_health_changed, signal player_shield_changed, _process(), DashGhost (dash_ghost.gd) (+35 more)

### Community 4 - "Drones, Mini-Crawlers & Combat Projectiles"
Cohesion: 0.05
Nodes (35): enemy_drone_zigzag.tscn (Scene), enemy_laser.tscn (Scene), enemy_mini_crawler.tscn (Scene), projectile_flame.tscn (Scene), projectile_grenade.tscn (Scene), apply_grenade_effect(), EnemyDrone (enemy_drone.gd), apply_grenade_effect() (+27 more)

### Community 5 - "Loot Crates, Corpse Pickups & Drops"
Cohesion: 0.07
Nodes (38): get_action_binding_text(), signal keybinds_updated, rebind_action(), corpse_pickup.tscn (Scene), dropped_item.tscn (Scene), loot_crate.tscn (Scene), CorpsePickup (corpse_pickup.gd), _apply_texture() (+30 more)

### Community 6 - "Python Sprite & Asset Generators"
Cohesion: 0.06
Nodes (18): build_faithful_bat_attack(), build_faithful_crouch(), build_faithful_pan_attack(), build_faithful_shoot(), build_faithful_walk(), extract_part(), build_smooth_8frame_walk_strip(), draw_scraps_humanoid_frame() (+10 more)

### Community 7 - "Crusher Boss AI"
Cohesion: 0.10
Nodes (41): signal boss_defeated, signal boss_health_changed, clear_combat_hazards(), clear_fire_hazards(), get_scaled_enemy_damage(), save_inventory_checkpoint(), BossCrusher (boss_crusher.gd), activate_boss() (+33 more)

### Community 8 - "HUD & Inventory UI"
Cohesion: 0.10
Nodes (21): get_bandage_count(), inventory_slot_ui.tscn (Scene), world_map.tscn (Scene), _close_inventory(), close_world_map(), _get_or_create_world_map(), _input(), _is_world_map_open() (+13 more)

### Community 9 - "Pause & Settings Menu"
Cohesion: 0.18
Nodes (32): apply_audio_settings(), PauseMenuUI (pause_menu.gd), _build_audio_page(), _build_controls_page(), _build_difficulty_page(), _build_gameplay_page(), _build_ui(), _build_warning_modal() (+24 more)

### Community 11 - "The Heap Level Controller"
Cohesion: 0.21
Nodes (16): configure_level_bounds(), TheHeapController (the_heap_controller.gd), _apply_heap_textures(), _configure_boss_arena(), _configure_player_bounds(), get_heap_progress(), _on_bandage_used(), _on_l1_crate_opened() (+8 more)

## Knowledge Gaps
- **1 isolated node(s):** `enemy_drone_zigzag.tscn (Scene)`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 97 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Player (player.gd)` connect `Player Controller, Movement & Hazards` to `GameManager & Main Menu`, `Godot Scenes, Patchers & Level Props`, `World Map UI & Biome Rendering`, `Drones, Mini-Crawlers & Combat Projectiles`, `Loot Crates, Corpse Pickups & Drops`, `Crusher Boss AI`, `HUD & Inventory UI`, `Pause & Settings Menu`, `HTML5 Canvas Prototype`, `The Heap Level Controller`, `Air Jump Visual Effect`?**
  _High betweenness centrality (0.360) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `Player (player.gd)` (e.g. with `take_damage()` and `take_damage()`) actually correct?**
  _`Player (player.gd)` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `enemy_drone_zigzag.tscn (Scene)` to the rest of the system?**
  _1 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `GameManager & Main Menu` be split into smaller, more focused modules?**
  _Cohesion score 0.0697980684811238 - nodes in this community are weakly interconnected._
- **Why does `WorldMapUI (world_map.gd)` connect `World Map UI & Biome Rendering` to `HUD & Inventory UI`, `GameManager & Main Menu`, `Player Controller, Movement & Hazards`, `The Heap Level Controller`?**
  _High betweenness centrality (0.219) - this node is a cross-community bridge._
- **Should `Godot Scenes, Patchers & Level Props` be split into smaller, more focused modules?**
  _Cohesion score 0.08038914490527393 - nodes in this community are weakly interconnected._
- **Why does `BossCrusher (boss_crusher.gd)` connect `Crusher Boss AI` to `GameManager & Main Menu`, `Godot Scenes, Patchers & Level Props`, `Player Controller, Movement & Hazards`, `Drones, Mini-Crawlers & Combat Projectiles`, `HUD & Inventory UI`?**
  _High betweenness centrality (0.120) - this node is a cross-community bridge._