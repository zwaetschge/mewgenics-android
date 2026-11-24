#!/bin/sh
# Rebuild libmain.so (incremental), sync the builder workspace, build the APK and install it.
#   tools/devdeploy.sh [serial]
set -e
cd "$(dirname "$0")/.."
SERIAL=${1:-192.168.1.104:44993}
PID=2b4578c2-c669-41b3-af92-a6d76012cf73
docker run --rm -v /srv/plum/projects/mewgenics-android:/w -v /srv/plum/projects/wind-waker-android/android-sdk:/sdk:ro -w /w -e JOBS=10 mew-dev:2 \
  sh -c 'sh tools/build_android_so.sh /w/gen > work/android_build.log 2>&1; echo EXIT $? >> work/android_build.log'
tail -1 work/android_build.log | grep -q "EXIT 0" || { tail -20 work/android_build.log; exit 1; }
sh tools/sync_builder.sh > /dev/null
node /app/scripts/mcp-call.mjs call android-builder android_build "{\"projectId\":\"$PID\",\"buildType\":\"debug\"}" > /dev/null 2>&1 || true
for i in $(seq 1 90); do
  st=$(node /app/scripts/mcp-call.mjs call android-builder android_get_project "{\"projectId\":\"$PID\"}" 2>&1 | grep -o '"status": *"[a-z_]*"' | head -1)
  case "$st" in *building*) sleep 10;; *) break;; esac
done
echo "build: $st"
node /app/scripts/mcp-call.mjs call android-builder android_install "{\"projectId\":\"$PID\",\"serial\":\"$SERIAL\"}" 2>&1 | grep -o '"output": "[^"]*"' | head -1
