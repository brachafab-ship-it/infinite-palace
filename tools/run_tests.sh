#!/usr/bin/env bash
# Runs the game's built-in automatic tests in headless Chrome and prints each result line.
# Usage:  bash tools/run_tests.sh            (all tests)
#         bash tools/run_tests.sh killtest   (only tests whose name contains "killtest")
# Each test is a URL hash ("hook"). The game runs a scripted scenario and writes the result into a data-* attribute.
set -u
cd "$(dirname "$0")/.."

# find Chrome (Windows / macOS / Linux)
CH=""
for c in "/c/Program Files/Google/Chrome/Application/chrome.exe" \
         "/c/Program Files (x86)/Google/Chrome/Application/chrome.exe" \
         "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "$(command -v google-chrome 2>/dev/null)" "$(command -v chromium 2>/dev/null)"; do
  [ -n "$c" ] && [ -x "$c" ] && { CH="$c"; break; }
done
[ -z "$CH" ] && { echo "Chrome not found"; exit 1; }

# file:// URL of index.html (works with spaces in the path)
ABS="$(pwd)/index.html"
case "$ABS" in /[a-z]/*) ABS="${ABS:1:1}:${ABS:2}"; ABS="${ABS^}";; esac   # /c/Users -> C:/Users (Git Bash)
URL="file:///${ABS// /%20}"
URL="${URL/file:\/\/\/\//file:///}"

# hook | attribute it writes | what a pass looks like
TESTS=(
  "auto&killtest|kill|state=dead within 3 shots"
  "auto&drivetest|drive|inCar=true, moved ~45-50 m, zombie=dead, out=true"
  "auto&nozombies&sidecrashtest|sidecrash|dead=false and meThrown=false everywhere; otherFlew=true only when the other vehicle is smaller (truck->car, car->moto), false otherwise"
  "auto&nozombies&lifetest|life|traffic>0, offRoad=0, lampDown=true, carDead=true"
  "auto&climbtest|climb|player reaches y≈3 and ≈6, zombie reaches the roof"
  "auto&towertest|tower|several flights (varies with the tower's random height), y climbs steadily to topY near the roof"
  "auto&moneytest|money|afterKill=8, afterBoss=258, slowOn/invisOn/shieldOn ~= durations, hpAfterShield=50 (blocked)"
  "auto&shoptest|shop|near=true, money drops after each buy, hp2 drop < 40 (armor absorbed half), up 0->1, fire 0->24"
  "auto&savetest|save|hasRaw=true, every field round-trips (money=777 etc.), idleGuardMoney=777 (idle start screen must not clobber the save)"
  "auto&bossattacktest|bossattack|city: exposed=2.2 + maybe carThrown; ice: exposed=2.2; wild: leapT=0.45; prison: maybe exposed=2.2+2 zombies, maybe exposed=0.0+zombies=1 (door-block branch finds no door in this test's city-only world, which is correct, not a bug)"
  "auto&liftpaneltest|liftpanel|openOk=true, after2: level=2 open=false, after9: level=2 open=true hasMsg=true (floor 9 not reached yet)"
  "auto&level=4&regentest|regen|floor 4 (prison): hp regenerates after 8s untouched, same as every other floor now"
  "auto&level=3&regentest|regen|floor 3 (wild): hp also regenerates passively now, on top of the heart-hunting bonus heal"
  "auto&weathertest|weather|rainVisible=true rainMat=true thunderFlashed=true; snowVisible=true snowMat=true; wildClear=true (floor 3 forces weather back to clear)"
  "auto&daynighttest|daynight|flippedToNight=true (day auto-flips to night once, after ~150s); rainOn=true, switchedToSnow=true, silenced=true"
  "auto&cloudtest|cloud|count=5 or 9, dimmerAtNight=true, moved=true (clouds drift slowly)"
  "auto&dusttest|dust|moved=true, recycled=true (motes drift up and loop), colorMatches=true (tinted by the floor's lamp color)"
  "auto&campfiretest|campfire|found=true, near=true, sparkGrew=true (campfire smoke particles spawn when the player is close)"
  "auto&shadowtest|shadow|mapEnabled=true, sunCastsShadow=true, expectShadows=true, followsPlayer=true (desktop); mobile&auto&shadowtest should show false/false/false/true"
  "auto&hidetest|hide|hidden=true"
  "auto&arttest|art|every floor: loaded=true, photo=N/N, sky=true, blockBullets=0; plants=true on city and wild; total=68"
  "auto&gunpictest|gunpic|loaded=true; sniper, fire, pierce, gold = photo, all others = 3d; no BAD"
  "auto&vehtest|veh|all six: photo=true, hit=true (bullets hit the body); wheels: scoot 2, moto 2, car 4, ambulance 4, truck 6, bus 4"
  "auto&noart&vehtest|veh|all six: photo=false, hit=true (simple box vehicles without the images)"
  "auto&noart&killtest|kill|state=dead within 3 shots (the game still works without the images)"
  "auto&desktop&helptest|help|start=false,f1=true,f1again=false,button=true,close=false (instructions closed while playing; F1 / button / ✕ toggle them)"
  "auto&musictest|music|every floor (and boss) schedules notes (counts>0, boss>normal), playing=city vol=0.56, O toggles true->false, saved=off, volOff=0"
  "auto&musiclevels|musiclevels|each tune: peak 0.2-0.95 (audible, no clipping), boss louder than normal"
  "auto&attacktest|attack|sawAt<0.5, minD≈1.3, hits>0, hpLost>0, aware≈29 (a zombie that sees the player keeps hunting ~30 s and attacks)"
  "auto&level=1&pedtest|peds|city: alive>0, kinds=walker, walkedAvg>3, inWall=0, meshes≈22-30, shot=dead, alerted>0"
  "auto&level=2&pedtest|peds|palace: alive>0, kinds from butler/chef/maid, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=3&pedtest|peds|wild: alive>0, kinds=tribe, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=4&pedtest|peds|prison: alive>0, kinds from doctor/guard/inmate, walkedAvg>0, inWall=0, shot=dead"
  "auto&nozombies&jumptest|jump|single ≈1.2 m, double ≈3.3 m"
  "auto&nozombies&falltest|fall|3m=0, 6m≈15, 12m≈58, 25m=dead; bench 0.53; car 1.48"
  "auto&nozombies&wildtest|wild|lion dies, heart heals, zebra flees, monkey jumps and dies"
  "auto&level=2&bosstest=0.12|boss|boss dead, lift appears"
  "auto&level=4&crushtest=in|crush|dead (caught in the door)"
  "auto&level=4&crushtest=safe|crush|alive"
  "auto&stuckfire|stuck|trigger released by itself"
  "mobile&auto&nozombies&touchtest|touch|joystick moves/turns, drag looks, fire shoots, jump vy=7.5, assist lock=true"
  "mobile&auto&drivetest|drive|same as drivetest, in phone mode"
  "mobile&auto&shadowtest|shadow|mapEnabled=false, sunCastsShadow=false, expectShadows=false, followsPlayer=false (shadows off on phones to protect performance, so there's no frustum to follow)"
)

# the tests are independent: run a few at a time (JOBS=1 for one by one), each in its own browser profile, and print them in order
JOBS="${JOBS:-4}"; TMP="$(mktemp -d)"; trap 'rm -rf "$TMP" 2>/dev/null' EXIT
WTMP="$(cygpath -m "$TMP" 2>/dev/null || echo "$TMP")"
run_one() {   # $1 = number, $2 = test line
  IFS='|' read -r hook attr expect <<< "$2"
  out=$("$CH" --headless=new --user-data-dir="$WTMP/p$1" --no-first-run --window-size=844,390 \
        --virtual-time-budget=20000 --dump-dom "$URL#$hook" 2>/dev/null | grep -oE "data-$attr=\"[^\"]*\"" | head -1)
  [ -z "$out" ] && touch "$TMP/failed"
  printf '\n▶ %s\n  expect: %s\n  got:    %s\n' "$hook" "$expect" "${out:-<no result — test did not finish or JS error>}" > "$TMP/$1.txt"
}
n=100
for t in "${TESTS[@]}"; do
  [ $# -gt 0 ] && [[ "${t%%|*}" != *"$1"* ]] && continue
  while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 0.2; done
  n=$((n + 1)); run_one "$n" "$t" &
done
wait
cat "$TMP"/*.txt 2>/dev/null
[ ! -e "$TMP/failed" ]
