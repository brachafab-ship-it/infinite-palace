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
  "auto&lighttest|light|calls: second number clearly smaller; skipped>0, back=true, lights=true, made=m16 only, slow=0.55, fast=1.00, cpuBound=1.00"
  "auto&drivetest|drive|inCar=true, moved ~45-50 m, zombie=dead, out=true"
  "auto&drifttest|drift|v1>12, gripSide<2.6 (normal turn holds), slideSide>3 (hand brake slides), marks>4, fov>3, endSide=0, bad=0"
  "auto&nozombies&sidecrashtest|sidecrash|dead=false and meThrown=false everywhere; otherFlew=true only when the other vehicle is smaller (truck->car, car->moto), false otherwise"
  "auto&nozombies&lifetest|life|traffic>0, offRoad=0, lampDown=true, carDead=true"
  "auto&weapons=none&climbtest|climb|stairY about 3.6; both zombies reach the player and hit (t<100): by the stairs (rode=0) and to floor 60 by the lift (rode=1)"
  "auto&buildingtest|building|with100 = buildings; every kind: 6 rooms seen, roof reached, no stuck"
  "auto&weapons=none&nodrops&talltest|tall|wentIn>=5/8, caught=1 x18, upstairs>=5, elsewhere=0, floors about 270/240/90, climbers about 240/600, stayedY<0.7, floorMs small"
  "auto&hidespots|hidespots|city: spots>0, blocked=0, notHidden=0"
  "auto&level=2&hidespots|hidespots|palace: spots>0, blocked=0, notHidden=0"
  "auto&level=3&hidespots|hidespots|wild: mountain caves and bushes, blocked=0, notHidden=0"
  "auto&level=4&hidespots|hidespots|prison: spots>0, blocked=0, notHidden=0"
  "auto&level=5&hidespots|hidespots|hospital: spots>0, blocked=0, notHidden=0"
  "auto&level=6&hidespots|hidespots|beach: spots>0, blocked=0, notHidden=0"
  "auto&level=7&hidespots|hidespots|fun fair: spots>0, blocked=0, notHidden=0"
  "auto&worldtest|worlds|floors 5, 6, 7: halls>=5, startFree=true, bad=0; fair moving>0"
  "auto&weapons=none&level=3&mountaintest|mountain|peak>6, caveY=0, atCave=true, zombieY>5, mountains>0"
  "auto&towertest|tower|bad=0, topY=300.6, floorsKept<=5"
  "auto&moneytest|money|afterKill=8, afterBoss=258, slowOn/invisOn/shieldOn ~= durations, hpAfterShield=50 (blocked)"
  "auto&shoptest|shop|near=true, money drops after each buy, hp2 drop < 40 (armor absorbed half), up 0->1, fire 0->24"
  "auto&savetest|save|hasRaw=true, every field round-trips (money=777, done=1+2+5 etc.), idleGuardMoney=777 (an idle game must not clobber the save)"
  "auto&lifttest|lift|built=true, home=true (the lift leads back to the main page), started=false"
  "auto&nozombies&hometest|home|oldSave=4/2/15 sel=5, lockedStays=true, picked=6, entered=6 playing=true, mapOpen/xOnTop/mapClosed=true, exit=true, won=6/3/12 fresh=1 fog=3, shop=true ammoRow=false, deadBtns/toMap=true, map2=page1 0/3/18, reset=21->0, kills=10/26/40/40"
  "auto&looktest|look|names=21, pics=42, different=5/5, weather=clear/snow/snow/rain, backToPlain=true (the colours go back exactly), map2 = the name with 2"
  "mobile&auto&nozombies&hometest|home|same as hometest, in phone mode (the big map opens by touching the small one)"
  "auto&bossattacktest|bossattack|city: exposed=2.2 + maybe carThrown; ice: exposed=2.2; wild: leapT=0.45; prison: maybe exposed=2.2+2 zombies, maybe exposed=0.0+zombies=1 (door-block branch finds no door in this test's city-only world, which is correct, not a bug)"
  "auto&weapons=none&liftpaneltest|liftpanel|openOk=true, floor150: open=true hasMsg=true (no such floor), floor5: open=false riding=true"
  "auto&level=4&regentest|regen|floor 4 (prison): hp regenerates after 8s untouched, same as every other floor now"
  "auto&level=3&regentest|regen|floor 3 (wild): hp also regenerates passively now, on top of the heart-hunting bonus heal"
  "auto&weathertest|weather|rainVisible=true rainMat=true thunderFlashed=true; snowVisible=true snowMat=true; wildClear=true (floor 3 forces weather back to clear)"
  "auto&daynighttest|daynight|day=true (always day, the old N / L / B keys do nothing); rainOn=true, switchedToSnow=true, silenced=true"
  "auto&cloudtest|cloud|count=5 or 9, dimmerAtNight=true, moved=true (clouds drift slowly)"
  "auto&dusttest|dust|moved=true, recycled=true (motes drift up and loop), colorMatches=true (tinted by the floor's lamp color)"
  "auto&campfiretest|campfire|found=true, near=true, sparkGrew=true (campfire smoke particles spawn when the player is close)"
  "auto&shadowtest|shadow|mapEnabled=true, sunCastsShadow=true, expectShadows=true, followsPlayer=true (desktop); mobile&auto&shadowtest should show false/false/false/true"
  "auto&nozombies&zanimtest|zanim|walk and run: slip<0.2 (planted feet do not slide), bad=0; deadY=6.1 (the dead stay on their floor), cast>0, blobGone=true"
  "auto&hidetest|hide|hidden=true"
  "auto&arttest|art|every floor: loaded=true, photo=N/N, sky=true, blockBullets=0; plants=true on city and wild; total=68"
  "auto&gunpictest|gunpic|loaded=true; all 14 weapons = photo; no BAD"
  "auto&gunaimtest|gunaim|all 14 weapons: no SHOT-BAD (the shot starts at the barrel), no AIM-BAD (aiming shows a centred sight); every weapon tip<0.25"
  "auto&vehtest|veh|all six: photo=true, hit=true (bullets hit the body); wheels: scoot 2, moto 2, car 4, ambulance 4, truck 6, bus 4"
  "auto&noart&vehtest|veh|all six: photo=false, hit=true (simple box vehicles without the images)"
  "auto&noart&killtest|kill|state=dead within 3 shots (the game still works without the images)"
  "auto&desktop&helptest|help|start=false,f1=true,f1again=false,button=true,close=false (instructions closed while playing; F1 / button / ✕ toggle them)"
  "auto&musictest|music|every floor (and boss) schedules notes (counts>0, boss>normal), playing=city vol=0.56, O toggles true->false, saved=off, volOff=0"
  "auto&musiclevels|musiclevels|each tune: peak 0.2-0.95 (audible, no clipping), boss louder than normal"
  "auto&attacktest|attack|sawAt<0.5, minD≈1.3, hits>0, hpLost>0, aware≈29 (a zombie that sees the player keeps hunting ~30 s and attacks)"
  "auto&nozombies&panictest|panic|near>0, fled=most of near, farther>3, crossed>0, screams>0, honks>0, inWall=0, calm=true"
  "auto&level=4&nozombies&panictest|panic|prison: near>0, fled>0, screams>0, honks=0, inWall=0, calm=true"
  "auto&citysoundlevels|citysound|every sound: peak between 0.01 and 1 (heard, not clipping)"
  "auto&level=1&meettest|meet|nobody walks through anybody: every minD>=0.6, sidewalk met>=20 of 24 with offWay<3, gotBy and gotPast>=36 of 40 (nobody gets stuck), several different reactions in both did lists, stillLeaning=0, bad=0"
  "auto&level=4&meettest|meet|prison: nobody walks through anybody: both minD>=0.6, gotBy and gotPast>=36 of 40 (nobody gets stuck), several different reactions in both did lists, stillLeaning=0, bad=0"
  "auto&level=1&pedwalktest|pedwalk|city people choose their own way: halls>1.8, cross>10, cut>10, stop>10, back>5, lanes>3, inWall=0, jump=0, died<=2"
  "auto&level=2&pedwalktest|pedwalk|other floors: halls>1.3 (they walk between halls), inWall=0, jump=0 (the city-only counts are 0)"
  "auto&level=1&pedtest|peds|city: alive>0, kinds=walker, walkedAvg>3, inWall=0, meshes≈22-30, shot=dead, alerted>0"
  "auto&level=2&pedtest|peds|palace: alive>0, kinds from butler/chef/maid, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=3&pedtest|peds|wild: alive>0, kinds=tribe, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=4&pedtest|peds|prison: alive>0, kinds from doctor/guard/inmate, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=5&pedtest|peds|hospital: alive>0, kinds from doctor/nurse/patient, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=6&pedtest|peds|beach: alive>0, walkedAvg>0, inWall=0, shot=dead"
  "auto&level=7&pedtest|peds|fun fair: alive>0, walkedAvg>0, inWall=0, shot=dead"
  "auto&nozombies&jumptest|jump|single ≈1.2 m, double ≈3.3 m"
  "auto&nozombies&falltest|fall|3m=0, 6m≈15, 12m≈58, 25m=dead; bench 0.53; car 1.48"
  "auto&nozombies&wildtest|wild|lion dies, heart heals, zebra flees, monkey jumps and dies"
  "auto&level=2&bosstest=0.12|boss|boss dead, lift appears"
  "auto&nodrops&typetest|types|4 kinds: top tank>2, crawler<0.9; hurt=true for all, bad=0, bodyShots tank 8-12; spitter shot+puddle true; bomber blew+neighbour true"
  "auto&bossmovetest|bossmoves|every boss kind: hurt>0, exposed>=2.2, bad=0; prison closest<3 (the hook pulls the player in)"
  "auto&bosslooks|bosslooks|all 7 bosses: parts>10, head=true, bad=0, no DEAD-BAD; walk = height/ankle: ankle 0.05-0.3"
  "auto&level=4&crushtest=in|crush|dead (caught in the door)"
  "auto&level=4&crushtest=safe|crush|alive"
  "auto&stuckfire|stuck|trigger released by itself"
  "mobile&auto&nozombies&touchtest|touch|joystick moves/turns, drag looks, fire shoots, jump vy=7.5, assist lock=true"
  "mobile&auto&drivetest|drive|same as drivetest, in phone mode"
  "auto&deadtest|dead|early=false, btns=true, shown=true, pic=true, dead=true, hiddenAfter=true, alive=true"
  "auto&noart&deadtest|dead|early=false, btns=true, shown=true, pic=false (plain red screen without the images), dead=true, hiddenAfter=true, alive=true"
  "auto&lite&shadowtest|shadow|light mode for weak graphics chips: mapEnabled=false, sunCastsShadow=false, expectShadows=false, lamps=3"
  "auto&lite&killtest|kill|state=dead within 3 shots"
  "mobile&auto&shadowtest|shadow|mapEnabled=false, sunCastsShadow=false, expectShadows=false, followsPlayer=false (shadows off on phones to protect performance, so there's no frustum to follow)"
)

# the tests are independent: run a few at a time (JOBS=1 for one by one), each in its own browser profile, and print them in order
JOBS="${JOBS:-4}"; TMP="$(mktemp -d)"; trap 'rm -rf "$TMP" 2>/dev/null' EXIT
WTMP="$(cygpath -m "$TMP" 2>/dev/null || echo "$TMP")"
run_one() {   # $1 = number, $2 = test line
  local t0=$SECONDS; IFS='|' read -r hook attr expect <<< "$2"
  out=$("$CH" --headless=new --user-data-dir="$WTMP/p$1" --no-first-run --window-size=844,390 \
        --virtual-time-budget=20000 --dump-dom "$URL#$hook" 2>/dev/null | grep -oE "data-$attr=\"[^\"]*\"" | head -1)
  [ -z "$out" ] && touch "$TMP/failed"
  printf '\n▶ %s  (%ss)\n  expect: %s\n  got:    %s\n' "$hook" "$((SECONDS - t0))" "$expect" "${out:-<no result — test did not finish or JS error>}" > "$TMP/$1.txt"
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
