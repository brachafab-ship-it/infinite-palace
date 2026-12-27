# Where the work stands (2026-12-27)

Goal of the current stage: make the game look realistic with AI images that the owner generates from prompts and hands back.

## Done
- Photo textures, skies, plants, effects, paintings and start screen on all four floors.
- First-person photo weapons: sniper, fire, pierce (laser), gold. Pond water, king portrait, soda billboard.
- Photo vehicles: all 14 images (car, ambulance, truck, bus, motorcycle, scooter) on 3D bodies, tinted per vehicle. Originals: folder `cars0`; rebuild only them with `-Src "<path>/cars0" -Only vehicles`.
- Zombies: new motion (planted feet, wind-up attack, directional flinch, staged fall) and shadows; daylight rebalanced on the open-air floors so sun shadows show (desktop).
- Special weapons: photo barrels end beside the crosshair, shots start at the barrel, and aiming brings up a reflex sight.
- Shots make people run away screaming and drivers honk; the city has traffic noise.
- All city buildings have 100 floors (`cityHigh`, `tallFlat`, `updateTall`): a four-room flat with a balcony on every floor, stairs and a lift. Only the floors around the player are real; the rest is a light shell. Zombies walk in, use the stairs and the lift, and appear on the player's floor.
- Hiding places on every level; climbable mountains with caves in the wild.
- Bosses: each one has its own body that fits its name (riot guard, ice giant, real gorilla with its own walk, prison butcher); `dressBoss`, `animGorilla`.
- All 14 weapons use the photo look: ten are painted at run time from the sniper/fire/pierce photos (`GUN_MAKE`, `recolour`, `lathe`), with the photo's own hands. A real `gun_<mode>_hand` image in the pack replaces the painted one. While aiming, the 3D model is shown with hands cut from the sniper photo (`HANDCUT`, `poseHands`).
- Driving: gradual acceleration, tyre grip and drift (hand brake + turn), body roll, tyre marks, speed widens the view.
- Four special zombies (`ZTYPES`): tank, crawler, spitter, bomber. Every boss has a second attack set (`bossNewAttack`, `bossMoves`).
- Three new worlds, floors 5 to 7: hospital, shipwreck beach, fun fair (`buildHospital`, `buildBeach`, `buildFun`), each with its own boss (`dressBoss2`). Floors repeat every 7.
- All tests in `tools/run_tests.sh` returned good results. Not tested on a real phone.

- Light mode for weak graphics chips (`LITE`, 2026-12-27): on the owner's laptop (Intel UHD, 1920x1080) about 14 pictures a second became about 48 when nothing else used the graphics chip. Chrome and Edge there ignore `powerPreference` and stay on the Intel chip, not the NVIDIA MX250.
- Start screen: gold title, clearer buttons, lighter shade over the picture. The vehicle images no longer delay it.
- Start screen picture: a ruined palace at sunset, made in Canva (design `DAHe76k-SX0`, "Infinite Palace - start screen"), 177 KB instead of 264 KB. The old picture is in git history.
- City billboards: a palace hotel and a zombie film, made in Canva (design `DAHe7_KopwE`). Sources in `tools/art/`; `build_assets.ps1` prefers the pictures there over the originals.
- Defeat screen picture `assets/ui_dead_bg.jpg` (Canva design `DAHe73vFuLU`, 135 KB): loaded in the background a few seconds into the game (`loadDeadPic`); without it the plain red screen is used. Test: `deadtest` (`deadtest=view` stays on the screen).
- Canva connector (`https://mcp.canva.com/mcp`) is added for this project on the owner's laptop only; its tools appear in a new session. Free Canva features only. New images replace old ones and stay small.

- Regions (2026-12-27): the main page is a map of 21 regions in groups of 3 (`openHome`, `renderHome`, test `hometest`); no buttons at the top while playing, progress bar with a skull (`#goal`), the big map is the pause menu, always day, always automatic fire. Kill target capped at 40. Every world comes in three looks (`LOOKS`: name, sky, light, colours, weather), so all 21 regions differ (test `looktest`). Map pictures `assets/map_1..21.jpg` and opening pictures `assets/open_1..21.jpg` are screenshots of the game: `tools/region_pics.sh`. The bosses are still the same 7.

## Next: ads (decided by the owner 2026-12-27, not started)
- After dying: watch an ad to go on from the same spot. The special weapons are lost only when "try again" or "back to the map" is pressed, so a third button in `#startBtns` can simply bring the player back to life.
- In the shop: some things can be bought by watching an ad instead of with money.
- Still open: which ad service. It must be free to use and suit a web game on GitHub Pages.

## Missing images (24), all have prompts on the prompt page
Page (private, opens only in the owner's Claude account): https://claude.ai/artifact/MJBoUZERbbbXZ6KnhV5KDJ
Its `HAVE` set lists what has arrived; add a file name there to hide its card.
- Weapons in hand (10, optional now: the game paints these itself), `gun_<key>_hand`: rifle, shotgun, minigun, boom, ice, shock, flame, acid, plasma, vortex. Start with rifle: it is the default weapon.
- Weapons from the side (14), `gun_<key>_side`: the ten above + sniper, fire, pierce, gold.

The owner's image generator often blocks weapon prompts, inconsistently. What passed: hands in the picture, "game prop" wording, no real weapon names.

## When new images arrive
1. Look at every image and match it by content; the generator's file names are arbitrary.
2. Add a line to `$defs` in `tools/build_assets.ps1` (game name, start of the original file name, mode, size). Modes: `tex`, `sky`, `green`, `black`, `gun`.
3. Build with ALL the original folders (they are not in git, the owner has them as `GameAssets.zip`, `Latest.zip` and `cars0`), or one pack with `-Only <pack>`:
   `powershell -ExecutionPolicy Bypass -File tools/build_assets.ps1 -Src "<path>/GameAssets,<path>/Latest"`
4. Weapon in hand: add its barrel tip to `GUN_PIC` in `index.html` (fractions of the photo, from the top left, then the size). The default rifle has `W.mode === "m16"`, so name the picture `gun_m16_hand`. `GUN_MAKE` sets a default tip for the painted ones: remove the weapon there when a real picture arrives.
   `acid` and `vortex` come on a magenta background (#FF00FF); `Stack` only removes green so far.
5. Not built yet: side photos on the pickups (`makePickupModel`) and on armed zombies (`equipZombie`).
6. Update the `arttest` total and the `gunpictest` expectation in `tools/run_tests.sh`, run all the tests, check screenshots, update the docs.

## Tools
- `tools/patch.ps1 <file> <patchfile>`: exact-string edits without Python. Blocks of `@@@OLD` / `@@@NEW` / `@@@END`; each OLD must match exactly once or nothing is written.
- Screenshot hooks: `showdrops=<weapon>`, `artview=<image name>`, `junglesview=pond`, `night`, `level=N`.
- Do not run two test suites at the same time: the overload makes tests fail for no real reason. The same goes for `JOBS=8`: tried on a 16-core computer, it was slower than 4 and a test failed.
