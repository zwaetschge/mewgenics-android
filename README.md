# Mewgenics — static recompilation for Android

The Steam build's `Mewgenics.exe` (x86-64, Win64) lifted to C and compiled natively for arm64,
running on its own Win64 runtime with SDL3 and OpenGL ES. No emulator, no Wine, no game data in
this repository or the APK: the player imports `Mewgenics.exe` and `resources.gpak` from their own
installation (launcher → "Spieldaten importieren", or USB copy), or loads them as the private Plum Hub
app's companion files, which land in `Android/obb/ch.plum.mewgenics/`.

- `runtime/` — Win64 runtime: loader, dispatch, kernel32, SDL3 dynapi bridge, OpenGL/GLES bridge,
  GLSL → ESSL translation, Steam fakes, host replacements for hot library code.
- `tools/` — catalog, lift post-passes (direct calls, shadow CPU), thunk generators, build/deploy scripts.
- `host/` — Linux debug host (Xvfb + Mesa). `android/` — the app (launcher + SDL3 activity).
- `port/RECOMP_STATUS.md` — what is verified on host and device. `AGENTS.md` — how to build and test.

Third-party sources are fetched with `tools/fetch_deps.sh`; the lifter is pcrecomp with
`tools/patches/pcrecomp-lift64-mewgenics.patch` and `tools/patches/pcrecomp-generate64-mewgenics.patch`.
