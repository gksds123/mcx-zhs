# mcx-zhs

Injected tweak for **Zombie High School** (`net.kernys.aooni`, build `26.1217.00`,
Unity `6000.3.18f1`, il2cpp metadata v39). Two features, no Zeus, no login.

| Feature | What it does | How |
|---|---|---|
| FPS 언락 | raises frame cap to target (default 120) | `UnityEngine.Application.set_targetFrameRate` + `QualitySettings.set_vSyncCount(0)` |
| >60 kick 우회 | kills the ADUC `FrameChecker` so high FPS doesn't force-exit | `Resources.FindObjectsOfTypeAll(FrameChecker)` → `Behaviour.set_enabled(false)` (auto, while FPS on) |
| 안개 제거 | disables the SightSystem fog-of-war | `SightSystemManager.DisableSightSystem()` |

No offsets are hardcoded. Every target is resolved **by name** at runtime through
the il2cpp API exported from `UnityFramework`, so a game update that keeps these
names keeps working. Any name that fails to resolve gates only its own feature and
logs one line (`[mcx] ...` via NSLog / Console).

## Files
```
src/config.h     target names + tunables (provenance tagged)
src/il2cpp.h     il2cpp runtime-API binding (dlsym) + helpers
src/features.*   resolver thread: FPS, frame-guard kill, defog
src/overlay.*    floating touch panel (2 switches + FPS stepper)
src/entry.mm     constructor: start engine, show overlay
build.sh         macOS/Xcode build -> mcx.dylib
Makefile         theos build (Linux/WSL, no Mac) -> libmcx.dylib
```

## 1. Build `mcx.dylib`

**macOS (Xcode CLT):**
```
./build.sh
```
**No Mac — Linux/WSL with theos** (https://theos.dev):
```
make
cp .theos/obj/libmcx.dylib mcx.dylib
```
Either way the output is an arm64 iOS dylib. (This box is Windows with no iOS
toolchain, so it was **not built here** — build on one of the above.)

## 2. Inject into the CLEAN ipa + sign (Windows-friendly)

Use the **clean decrypted original** `Zombie_High_School_26.1217.00_zeus_v1.ipa`
(not the Zeus-signed install — this cuts Zeus out entirely).

**Sideloadly (Windows):**
1. Open Sideloadly, drag in the clean `.ipa`.
2. Advanced options → **Inject dylib/framework** → pick `mcx.dylib`.
   (Sideloadly copies it into `Payload/aooni.app/Frameworks/`, adds the
   `LC_LOAD_DYLIB`, and fixes the install path.)
3. Enter **your own** Apple ID, Start. It signs with your personal cert and
   installs to the iPad over USB.

**eSign (on-device):** import the clean ipa → Sign → add `mcx.dylib` under tweaks
→ sign with your cert → install. Do **not** sign the Zeus build.

> Your Apple ID / cert is entered by you in Sideloadly or eSign — never shared here.
> A free Apple ID cert lasts 7 days; a paid dev cert lasts a year.

## 3. Verify in-game
- On launch: no Zeus login (there is no Zeus wrapper anymore).
- Overlay panel appears top-left (draggable). FPS switch on by default.
- `[mcx]` line in Console/log shows resolution: `fps=ok guard=ok defog=ok`.
  Any `gated` entry prints the exact symbol that didn't resolve + the recipe.
- Toggle 안개 제거; set target FPS with the stepper (30–240).

## If something gates
Re-dump this exact build with a metadata-v39-capable Il2CppDumper/Cpp2IL and
confirm the gated name:
- defog → `SightSystemManager` namespace + `DisableSightSystem` arg count
- guard → `FrameChecker` namespace + that it derives from `Behaviour`
Update the matching `#define` in `src/config.h` and rebuild.
