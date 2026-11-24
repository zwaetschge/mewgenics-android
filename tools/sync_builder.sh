#!/bin/sh
# Mirror android/ (incl. the prebuilt jniLibs) into the android-builder workspace, which is
# owned by uid 1100 (written through a Geekom container). Replaces the template app sources.
set -e
cd "$(dirname "$0")/.."
WS=/mnt/user/AI/plum-code/android-app-creator/projects/2b4578c2-c669-41b3-af92-a6d76012cf73
docker run --rm -u 1100:1100 -v /srv/plum/projects/mewgenics-android/android:/src:ro -v $WS:/dst debian:bookworm-slim \
  sh -c 'rm -rf /dst/app/src/main/java /dst/app/src/main/kotlin /dst/app/src/main/res /dst/app/build.gradle /dst/build.gradle /dst/settings.gradle;
         cd /src && tar --exclude=./app/build --exclude=./.gradle --exclude=./build --exclude=./local.properties --exclude=./native -cf - . | (cd /dst && tar -xf -)'
echo "synced to $WS"
