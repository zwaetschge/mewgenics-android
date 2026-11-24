#!/bin/sh
# usage: tools/hostrun.sh <name> <seconds> [extra env assignments...]
# Runs build/host/mewhost under Xvfb with the game data mounted read-only; log in work/<name>.log,
# frame captures in work/shots/<name>/.
name=$1; secs=$2; shift 2
docker rm -f mew-run-$name >/dev/null 2>&1
docker run --rm --name mew-run-$name \
  -v /srv/plum/projects/mewgenics-android:/w -v "/mnt/cache/Roms/Recomps to do/Mewgenics":/game:ro -w /w \
  -e W64_TIMEOUT=$secs -e XVFB_SIZE -e W64_SHOT_DIR=/w/work/shots/$name -e SDL_AUDIO_DRIVER=dummy "$@" \
  mew-dev:2 sh -c "rm -rf work/shots/$name; mkdir -p work/user work/shots; Xvfb :9 -screen 0 ${XVFB_SIZE:-1600x900}x24 >/dev/null 2>&1 & sleep 1; DISPLAY=:9 build/host/mewhost /game /game/Mewgenics.exe /w/work/user > work/$name.log 2>&1; echo EXIT \$? >> work/$name.log"
tail -40 work/$name.log
