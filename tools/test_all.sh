#!/usr/bin/env bash
# All automatic checks: touch tests, suites, audio, pictures of both renderers. Never more than JOBS Godots at a time, because the
# touch tests watch the clock. ONLY="play" or ONLY="suites" runs one half.
cd "$(dirname "$0")/.."
SUITES="${SUITES:-save afk rules gone ways guests people feasts shelf works rides districts toys statues goals party monkey texts visitors family scenes1 scenes2 scenes3}"
PARTS="${PARTS:-buttons1 buttons2 buttons3 buttons4 buttons5 buttons6 start hands menus guest family feast plans works district toys statue}"
one() {
  case "$1" in
    p) LIMIT=170 tools/g.sh play part=$2 > shots/p_$2.txt 2>&1 ;;
    w) LIMIT=170 tools/g.sh play part=$2 size=1280x720 > shots/w_$2.txt 2>&1 ;;
    s) LIMIT=110 tools/g.sh suite $2 > shots/s_$2.txt 2>&1 ;;
    a) tools/g.sh test res://tests/test_audio.tscn > shots/audio.txt 2>&1 ;;
    r) bash tools/same.sh > shots/same.txt 2>&1 ;;
  esac
}
export -f one
{
  [[ "$ONLY" == suites ]] || for x in $PARTS; do echo "p $x"; echo "w $x"; done
  [[ "$ONLY" == play ]] || { for x in $SUITES; do echo "s $x"; done; echo "a x"; echo "r x"; }
} | xargs -P "${JOBS:-9}" -L1 bash -c 'one "$@"' _
[[ "$ONLY" == play ]] || for x in $SUITES; do grep -hE "FAIL|SUITE|SCRIPT" shots/s_$x.txt | head -8; done
[[ "$ONLY" == suites ]] || for x in $PARTS; do grep -hE "FAIL|PLAY|SCRIPT" shots/p_$x.txt shots/w_$x.txt | head -12; done
[[ "$ONLY" == play ]] || { grep -iE "missing|wanted" shots/audio.txt | head -3; grep -hE "FAIL|SAME" shots/same.txt; }
