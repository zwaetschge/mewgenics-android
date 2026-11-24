# Project: mewgenics-android

Static recompilation of Mewgenics (PC, Steam build in `/mnt/cache/Roms/Recomps to do/Mewgenics/`)
for Android arm64. x86-64 `Mewgenics.exe` → C (pcrecomp `lift64_cpu` via `generate64.py`, plus own
post passes) → NDK clang → `libmain.so`, own Win64 runtime, SDL3 + OpenGL ES on the device.
No Wine/Box64/emulator. Status/evidence ledger: `port/RECOMP_STATUS.md`.

## Source and legal boundary
- `ref/Mewgenics.exe` SHA-256 4127cd6a792ae528bca6f65a8873dd61789591937d87656c2b586a5e30eb77ea (gitignored).
- Data: `resources.gpak` 5.1 GB, read at run time from the device, never in the APK/repo. On Plum Hub the
  user's own copy (`Mewgenics.exe`, `resources.gpak`) is attached to the app as companion files
  (app_assets, targetPath `/sdcard/Android/obb/ch.plum.mewgenics/`); the launcher runs from the imported copy
  (`files/game`) or else from the app's OBB folder. The Hub app's visibility is the owner's choice (friends):
  publish updates with `visibility: friends`, never reset it to private.
- Never commit game files, `gen/`, `build/`, `work/`, `.so` or APKs.

## Target facts
- PE32+ x64, MSVC static CRT, image base 0x140000000, entry 0x140D3E8AC, relocations + TLS.
- SDL 3.2.12 statically linked **with dynapi**: jump table at 0x1412E7000, 1232 slots (SDL_dynapi_procs.h order).
- OpenGL 3.2 core, GLSL 150, GLEW-style loader through `wglGetProcAddress`; multi-draw indirect and
  persistent mapped buffers when available. Textures: the game DXT5-compresses its atlases itself.
- Fixed update rate = display refresh rate (must never be 0); Steam API 7 imports (faked).

## Pipeline (docker image `mew-dev:2` on Geekom; repo at /w)
- Catalog: `tools/pdata_catalog.py ref/Mewgenics.exe work/funcs.txt`.
- Lift + post passes: `sh tools/regen.sh` → generate64 into gen.new, `tools/directcalls.py` (known targets
  become direct C calls; `config/keep_dispatch.txt` keeps dispatch for host overrides), `tools/shadowcpu.py`
  (per-function local CPU copy; skips EH functions and > 6000-line init functions), then copies only the
  changed files into gen/ so unchanged units are not recompiled.
- Lifter fixes live in `third_party/pcrecomp/tools/lift/lift64_cpu.py` (atomics, div128, bswap, …).
- Thunk generators: `tools/gen_sdl_thunks.py` (SDL dynapi → host SDL3), `tools/gen_gl_thunks.py` (gl.xml).

## Runtime (`runtime/src`)
core.c (loader, dispatch, TEB/PEB/TLS, threads registry, watchdog `W64_WATCH`, profiler `W64_PROF`, overrides),
k32_*.c (kernel32), w32_stubs.c (GUI DLLs), steam.c, sdl_bridge.c (+ generated sdl_thunks.c), gl_bridge.c
(+ generated gl_thunks.c), gl_es.c (ES translation), glsl_xlate.cpp (glslang + SPIRV-Cross), hle_libs.c
(host miniz/stb_dxt for the hottest library code), fmt.c (Win64 varargs printf), input_script.c.

## Host loop
- Build: `sh tools/build_stale.sh && sh tools/hostlink.sh` (in mew-dev:2) → `build/host/mewhost`.
- Run: `XVFB_SIZE=1280x720 tools/hostrun.sh <name> <secs> -e W64_SHOT_EVERY=10 [-e W64_GLES=1 -e W64_NO_S3TC=1]
  [-e W64_INPUT="120:click:90:466,…"]` → `work/<name>.log`, `work/shots/<name>/*.ppm`.
- Live interactive session: run `build/host/mewhost` in a detached container with `W64_INJECT_FILE=<file>`
  (append lines: `click x y`, `move x y`, `rclick x y`, `tap x y`, `tap2 x y`, `tdown/tmove/tup x y` = finger
  drag, `down/up x y`, `key Name`) and `W64_SHOT_DIR=<dir>`; `touch <dir>/req` makes the next frame land in
  `<dir>/req.ppm`. `W64_TOUCH=1` enables the Android touch filter on the host, `W64_EVLOG=1` logs mouse events.
- Debug: gdb works in the container with `--cap-add=SYS_PTRACE --security-opt seccomp=unconfined`;
  host symbols are `L_<guest va>`; `c_->r14` is at offset 112 of the CPU struct.
- The game's own log: `work/user/pref/Glaiel Games/Mewgenics/<steamid>/logs/debug.log`.

## Android
- `.so`: `docker run … -v /srv/plum/projects/wind-waker-android/android-sdk:/sdk:ro mew-dev:2 sh tools/build_android_so.sh /w/gen`.
- APK: android-builder project `2b4578c2-c669-41b3-af92-a6d76012cf73`; `tools/sync_builder.sh` then `android_build`.
- Game data on a test device: temporary nginx (`docker run -d --name mew-serve -p 18082:80 -v "<Mewgenics dir>":/usr/share/nginx/html:ro nginx:alpine`,
  stop it afterwards), `curl` into `/sdcard/Android/data/ch.plum.mewgenics/files/game/`.
- Debug switches on a device: `setprop debug.mew.env "W64_TRACE=1;W64_GLCHECK=1"` (clear it afterwards);
  input injection: `setprop debug.mew.inject "<n>:tap:x:y"` (new `<n>` per event; also tap2/key; clear it afterwards);
  runtime log also in `files/user/runtime.log`.
- Render size: MewActivity limits the surface to 1920 px wide (W64_RENDER_SIZE for the runtime) unless the
  launcher option "Volle Bildschirmauflösung" is set; `MewActivity` is not exported, start it through the launcher.
- Profiling: `W64_PROF=1` (top guest functions + imports per 20 s window), `W64_GLSTAT=1` (import calls per
  frame, glCopyTexSubImage2D volume) in `debug.mew.env`.
- Test devices are shared with other sessions: check `adb_current_activity` / CPU load before taking focus.
