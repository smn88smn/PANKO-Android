#!/usr/bin/env python3
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
required=[
 "project.godot","scenes/main.tscn","scripts/game.gd","scripts/fighter.gd",
 "scripts/arena.gd","assets/textures/arena_stone.png","assets/textures/nebula.png"
]
missing=[p for p in required if not (root/p).is_file()]
if missing:
 print("MISSING:", *missing, sep="\n"); sys.exit(1)
for p in ["scripts/game.gd","scripts/fighter.gd","scripts/arena.gd"]:
 text=(root/p).read_text(encoding="utf-8")
 if "\t" in text: pass
 if len(text)<1000: print("WARN short script:",p)
print("Static file check passed. This does NOT replace Godot editor/runtime testing.")
