# Keeley and Sniper: Walk the North Pole

An open-world North Pole in Godot 4.8. No quests or goals: pick a dog and explore.

- Play on Windows: `build/windows/North Pole.exe`
- Web build: `build/web` (needs a web server)
- Rebuild both: `sh tools/build.sh`
- Checks: `sh tools/godot.sh --headless -- --autotest`, `sh tools/godot.sh -- --perf`, `-- --play=shots`, `-- --shots=shots`

Code: `scripts/world.gd` (places and roads), `npc.gd` (elves, robots, Santa), `reindeer.gd`, `dog.gd`, `companion.gd`, `train.gd`, `sleigh.gd`, `day.gd`, `hud.gd`.
Characters are the painted sprites from You Can't Download Christmas; the reindeer were painted to match.

Play in a browser: https://jbarlek3-web.github.io/North-Pole-You-Cant-Download-Christmas-Godot/

© 2026 jbarlek3-web. All rights reserved. Made with Godot Engine.
