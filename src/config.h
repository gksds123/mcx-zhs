// mcx-zhs — injected tweak for Zombie High School (net.kernys.aooni)
// Target provenance (names resolved at runtime; no offsets hardcoded):
//   [bundle net.kernys.aooni | ShortVer 26.1217.00 / build 26.1217.02]
//   [engine Unity 6000.3.18f1 | il2cpp metadata v39 | dump 2026-12-20]
// All build-dependent data below are il2cpp SYMBOL NAMES read from
// global-metadata.dat of the above build. They are resolved live via the
// il2cpp runtime API exported from UnityFramework. A name that fails to
// resolve gates its own feature and prints one line; nothing else stops.
#pragma once

// ---- FPS ----
// UnityEngine.Application.set_targetFrameRate(int) / QualitySettings.set_vSyncCount(int)
#define MCX_FPS_DEFAULT        120     // applied target frame rate when FPS feature on
#define MCX_FPS_MIN            30
#define MCX_FPS_MAX            240
#define MCX_FPS_STEP           30
#define MCX_FPS_APPLY_MS       1000    // re-apply interval (game may reset the cap)

// ---- FPS guard (>60 => kick) ----
// Game-side anti-cheat FrameChecker (ADUC module). Detects abnormal frame
// timing and fires CheatDetected -> ForceExit. Neutralized by finding live
// instances and disabling the Behaviour. [names | build 26.1217.00 | dump 2026-12-20]
//   \Assets\Game\Scripts\ADUC\CommonComponents\FrameChecker.cs
#define MCX_FC_CLASS        "FrameChecker"
#define MCX_FC_NS_PRIMARY   "Game.Scripts.ADUC.CommonComponents"
#define MCX_FC_NS_FALLBACK1 "Game.Scripts.ADUC"
#define MCX_FC_NS_FALLBACK2 ""                 // global namespace

// ---- Defog (SightSystem / fog-of-war) ----
// [names | build 26.1217.00 | dump 2026-12-20 | from metadata, not yet verified live]
#define MCX_SS_NS_PRIMARY   "Game.Scripts.Scenes.Scene_Game.SightSystem"
#define MCX_SS_NS_FALLBACK  "Game.Scripts.Scenes.Common.Reboot.SightSystem"
#define MCX_SS_CLASS        "SightSystemManager"
#define MCX_SS_DISABLE      "DisableSightSystem"
#define MCX_SS_ENABLE       "EnableSightSystem"
#define MCX_SS_GETMGR       "GetSightSystemManager"   // tried as static instance accessor
#define MCX_DEFOG_APPLY_MS  500       // re-assert disabled state

// ---- Assemblies / images ----
#define MCX_IMG_GAME        "Assembly-CSharp"
#define MCX_IMG_CORE        "UnityEngine.CoreModule"

// ---- Logging ----
#define MCX_LOG_PREFIX      "[mcx] "
