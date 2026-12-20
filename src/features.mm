// features.mm — resolves il2cpp symbols by name and applies FPS + defog.
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <stdatomic.h>
#include <string.h>
#include <stdarg.h>
#include <unistd.h>
#include "features.h"
#include "il2cpp.h"
#include "config.h"

static atomic_int  g_defog       = 0;
static atomic_int  g_fps_on      = 1;                 // FPS on by default
static atomic_int  g_fps_target  = MCX_FPS_DEFAULT;

static atomic_int  g_fps_ready   = 0;
static atomic_int  g_defog_ready = 0;
static char        g_status[160] = "mcx: starting";

// Resolved once on the worker thread.
static const MethodInfo* m_setFps   = NULL;
static const MethodInfo* m_setVsync = NULL;
static const MethodInfo* m_ssDisable = NULL;
static const MethodInfo* m_ssEnable  = NULL;
static const MethodInfo* m_ssGetMgr  = NULL;
static void*             g_ssInstance = NULL;         // NULL => treat Disable/Enable as static

// FrameChecker (>60fps kick guard) neutralization.
static const MethodInfo* m_findObjs   = NULL;         // Resources.FindObjectsOfTypeAll(Type)
static const MethodInfo* m_setEnabled = NULL;         // Behaviour.set_enabled(bool)
static Il2CppObject*     g_fcType     = NULL;         // typeof(FrameChecker)
static atomic_int        g_fc_ready   = 0;

static void mcx_log(const char* fmt, ...) {
    char buf[256];
    va_list ap; va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);
    NSLog(@"%s%s", MCX_LOG_PREFIX, buf);
}

static void mcx_set_status(const char* s) {
    strncpy(g_status, s, sizeof(g_status) - 1);
    g_status[sizeof(g_status) - 1] = '\0';
}

// ---- public setters/getters ----
void mcx_set_defog(int on)      { atomic_store(&g_defog, on ? 1 : 0); }
int  mcx_get_defog(void)        { return atomic_load(&g_defog); }
void mcx_set_fps_on(int on)     { atomic_store(&g_fps_on, on ? 1 : 0); }
int  mcx_get_fps_on(void)       { return atomic_load(&g_fps_on); }
int  mcx_get_fps_target(void)   { return atomic_load(&g_fps_target); }
void mcx_set_fps_target(int f)  {
    if (f < MCX_FPS_MIN) f = MCX_FPS_MIN;
    if (f > MCX_FPS_MAX) f = MCX_FPS_MAX;
    atomic_store(&g_fps_target, f);
}
const char* mcx_status(void)    { return g_status; }

// Try to grab a SightSystemManager instance via the static getter (if it is one).
static void mcx_acquire_ss_instance(void) {
    if (g_ssInstance || !m_ssGetMgr) return;
    Il2CppObject* inst = NULL;
    if (mcx_invoke(m_ssGetMgr, NULL, NULL, &inst) && inst) {
        g_ssInstance = inst;
        mcx_log("SightSystemManager instance acquired via %s", MCX_SS_GETMGR);
    }
}

static void mcx_resolve(Il2CppDomain* dom) {
    // ---- FPS: UnityEngine.CoreModule ----
    const Il2CppImage* core = mcx_image(dom, MCX_IMG_CORE);
    Il2CppClass* appClass = mcx_class(core, "UnityEngine", "Application");
    Il2CppClass* qsClass  = mcx_class(core, "UnityEngine", "QualitySettings");
    m_setFps   = mcx_method(appClass, "set_targetFrameRate", 1, 1);
    m_setVsync = mcx_method(qsClass,  "set_vSyncCount",      1, 1);
    if (m_setFps) {
        atomic_store(&g_fps_ready, 1);
        mcx_log("FPS resolved (set_targetFrameRate%s)", m_setVsync ? " + set_vSyncCount" : "");
    } else {
        mcx_log("FPS gate: set_targetFrameRate not found in %s — feature off. "
                "recipe: confirm UnityEngine.Application.set_targetFrameRate in CoreModule", MCX_IMG_CORE);
    }

    // ---- FPS guard: neutralize FrameChecker (ADUC) ----
    Il2CppClass* resCls = mcx_class(core, "UnityEngine", "Resources");
    Il2CppClass* behCls = mcx_class(core, "UnityEngine", "Behaviour");
    m_findObjs   = mcx_method(resCls, "FindObjectsOfTypeAll", 1, 1);
    m_setEnabled = mcx_method(behCls, "set_enabled", 1, 1);
    const Il2CppImage* game0 = mcx_image(dom, MCX_IMG_GAME);
    Il2CppClass* fc = mcx_class(game0, MCX_FC_NS_PRIMARY, MCX_FC_CLASS);
    if (!fc) fc = mcx_class(game0, MCX_FC_NS_FALLBACK1, MCX_FC_CLASS);
    if (!fc) fc = mcx_class(game0, MCX_FC_NS_FALLBACK2, MCX_FC_CLASS);
    if (fc) g_fcType = mcx_type_object(fc);
    if (m_findObjs && m_setEnabled && g_fcType) {
        atomic_store(&g_fc_ready, 1);
        mcx_log("fps-guard resolved (FrameChecker disable path ready)");
    } else {
        mcx_log("fps-guard gate: FrameChecker/Resources path incomplete (fc=%d find=%d setEnabled=%d) — "
                ">60fps may still kick. recipe: confirm FrameChecker namespace + that it is a Behaviour",
                fc ? 1 : 0, m_findObjs ? 1 : 0, m_setEnabled ? 1 : 0);
    }

    // ---- Defog: Assembly-CSharp SightSystemManager ----
    const Il2CppImage* game = mcx_image(dom, MCX_IMG_GAME);
    Il2CppClass* ss = mcx_class(game, MCX_SS_NS_PRIMARY, MCX_SS_CLASS);
    const char* usedNs = MCX_SS_NS_PRIMARY;
    if (!ss) { ss = mcx_class(game, MCX_SS_NS_FALLBACK, MCX_SS_CLASS); usedNs = MCX_SS_NS_FALLBACK; }
    if (ss) {
        m_ssDisable = mcx_method(ss, MCX_SS_DISABLE, 0, 1);
        m_ssEnable  = mcx_method(ss, MCX_SS_ENABLE,  0, 1);
        m_ssGetMgr  = mcx_method(ss, MCX_SS_GETMGR,  0, 0);
        mcx_acquire_ss_instance();
        if (m_ssDisable) {
            atomic_store(&g_defog_ready, 1);
            mcx_log("defog resolved (%s.%s, instance=%s)", usedNs, MCX_SS_DISABLE,
                    g_ssInstance ? "yes" : "static/none");
        } else {
            mcx_log("defog gate: %s found but %s missing — feature off. "
                    "recipe: xref SightSystemManager in the dump for the disable method name/argc",
                    MCX_SS_CLASS, MCX_SS_DISABLE);
        }
    } else {
        mcx_log("defog gate: %s not found in %s (ns %s / %s) — feature off. "
                "recipe: re-dump and confirm the SightSystem namespace for this build",
                MCX_SS_CLASS, MCX_IMG_GAME, MCX_SS_NS_PRIMARY, MCX_SS_NS_FALLBACK);
    }

    char s[160];
    snprintf(s, sizeof(s), "mcx: fps=%s guard=%s defog=%s",
             atomic_load(&g_fps_ready) ? "ok" : "gated",
             atomic_load(&g_fc_ready) ? "ok" : "gated",
             atomic_load(&g_defog_ready) ? "ok" : "gated");
    mcx_set_status(s);
}

// Disable every live FrameChecker Behaviour so high FPS does not trigger a kick.
static void mcx_kill_framechecker(void) {
    if (!atomic_load(&g_fc_ready)) return;
    void* a[1] = { g_fcType };                      // Type is a reference -> pass the object
    Il2CppObject* arr = NULL;
    if (!mcx_invoke(m_findObjs, NULL, a, &arr) || !arr) return;
    uint32_t n = mcx_array_count(arr);
    void** items = mcx_array_items(arr);
    uint8_t off = 0;                                // bool false
    for (uint32_t i = 0; i < n; i++) {
        void* comp = items[i];
        if (!comp) continue;
        void* ea[1] = { &off };
        mcx_invoke(m_setEnabled, comp, ea, NULL);   // Behaviour.set_enabled(false)
    }
}

static void mcx_apply_fps(void) {
    if (!atomic_load(&g_fps_ready) || !atomic_load(&g_fps_on)) return;
    int32_t v = (int32_t)atomic_load(&g_fps_target);
    void* a1[1] = { &v };
    mcx_invoke(m_setFps, NULL, a1, NULL);          // static method -> obj NULL
    if (m_setVsync) {
        int32_t z = 0; void* a2[1] = { &z };
        mcx_invoke(m_setVsync, NULL, a2, NULL);
    }
}

static void mcx_apply_defog(int prev_on) {
    if (!atomic_load(&g_defog_ready)) return;
    int on = atomic_load(&g_defog);
    if (on) {
        if (!g_ssInstance) mcx_acquire_ss_instance();
        mcx_invoke(m_ssDisable, g_ssInstance, NULL, NULL);  // obj NULL == static call
    } else if (prev_on && m_ssEnable) {
        // restore fog once when the user turns defog off
        mcx_invoke(m_ssEnable, g_ssInstance, NULL, NULL);
    }
}

static void* mcx_worker(void* arg) {
    (void)arg;
    pthread_setname_np("mcx");

    // Wait for the il2cpp runtime to finish booting.
    Il2CppDomain* dom = NULL;
    for (int i = 0; i < 1200; i++) {               // up to ~4 min
        dom = mcx_domain();
        if (dom && mcx_image(dom, MCX_IMG_CORE)) break;
        dom = NULL;
        usleep(200 * 1000);
    }
    if (!dom) {
        mcx_log("il2cpp runtime never came up — features disabled");
        mcx_set_status("mcx: il2cpp not found");
        return NULL;
    }

    g_cpp.thread_attach(dom);                       // this thread may call managed code
    mcx_resolve(dom);

    const int tick_ms = 250;
    int fps_acc = 0, defog_acc = 0, prev_defog = 0;
    for (;;) {
        fps_acc   += tick_ms;
        defog_acc += tick_ms;
        // Keep the >60 guard down on every tick while FPS is on (fast, cheap).
        if (atomic_load(&g_fps_on)) mcx_kill_framechecker();
        if (fps_acc >= MCX_FPS_APPLY_MS)   { mcx_apply_fps();  fps_acc = 0; }
        if (defog_acc >= MCX_DEFOG_APPLY_MS){ mcx_apply_defog(prev_defog); prev_defog = atomic_load(&g_defog); defog_acc = 0; }
        usleep(tick_ms * 1000);
    }
    return NULL;
}

void mcx_features_start(void) {
    static atomic_int started = 0;
    int expected = 0;
    if (!atomic_compare_exchange_strong(&started, &expected, 1)) return;
    pthread_t th;
    pthread_create(&th, NULL, mcx_worker, NULL);
    pthread_detach(th);
}
