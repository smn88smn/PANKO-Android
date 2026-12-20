#!/usr/bin/env python3
"""Static project integrity check; does not parse or run GDScript."""
from pathlib import Path
import re, sys
root = Path(__file__).resolve().parents[1]
required = [
    'project.godot', 'scenes/main.tscn', 'scripts/game.gd',
    'scripts/fighter.gd', 'scripts/arena.gd',
    'assets/textures/arena_stone_detail.png',
    'assets/textures/arena_stone_normal.png',
    'assets/textures/island_grass.png',
    'assets/textures/hero_0_armor.png', 'assets/textures/hero_1_armor.png',
    'assets/textures/hero_2_armor.png', 'assets/textures/hero_3_armor.png',
    'assets/textures/hero_4_armor.png', 'assets/textures/hero_5_armor.png',
    'assets/textures/nebula.png', 'assets/ui/arcane_rune_decal.png'
]
missing = [f for f in required if not (root/f).is_file()]
if missing:
    print('MISSING:', *missing, sep='\n')
    sys.exit(1)
errors=[]
for script in ['scripts/game.gd','scripts/fighter.gd','scripts/arena.gd']:
    text=(root/script).read_text(encoding='utf-8')
    if '\t' in text:
        print('INFO: tabs present in',script)
    for path in re.findall(r'"(res://[^"\n]+)"', text):
        if not (root/path.removeprefix('res://')).exists():
            errors.append(f'{script}: missing resource {path}')
if errors:
    print('\n'.join(errors)); sys.exit(1)
print('Static project integrity passed: required files and referenced res:// resources exist.')
print('GDScript parser/runtime and Android export tests still require Godot 4.3+.')
