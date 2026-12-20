// il2cpp.h — minimal runtime-API binding.
// The il2cpp_* symbols are exported from UnityFramework, which is loaded in the
// same process as this injected dylib, so dlsym(RTLD_DEFAULT, ...) finds them.
// We treat every il2cpp handle as opaque (void*); only method->methodPointer
// layout is assumed, and that (field 0 of MethodInfo) is stable across versions.
#pragma once
#include <dlfcn.h>
#include <stdio.h>
#include <stdint.h>
#include "config.h"

typedef void  Il2CppDomain;
typedef void  Il2CppAssembly;
typedef void  Il2CppImage;
typedef void  Il2CppClass;
typedef void  Il2CppThread;
typedef void  Il2CppObject;
typedef void  Il2CppException;
typedef void  MethodInfo;

typedef Il2CppDomain*         (*t_domain_get)(void);
typedef Il2CppThread*         (*t_thread_attach)(Il2CppDomain*);
typedef const Il2CppAssembly* (*t_assembly_open)(Il2CppDomain*, const char*);
typedef const Il2CppImage*    (*t_assembly_image)(const Il2CppAssembly*);
typedef Il2CppClass*          (*t_class_from_name)(const Il2CppImage*, const char*, const char*);
typedef const MethodInfo*     (*t_method_from_name)(Il2CppClass*, const char*, int);
typedef Il2CppObject*         (*t_runtime_invoke)(const MethodInfo*, void*, void**, Il2CppException**);
typedef const void*           (*t_class_get_type)(Il2CppClass*);
typedef Il2CppObject*         (*t_type_get_object)(const void*);
typedef uint32_t              (*t_array_length)(Il2CppObject*);

typedef struct {
    t_domain_get       domain_get;
    t_thread_attach    thread_attach;
    t_assembly_open    assembly_open;
    t_assembly_image   assembly_image;
    t_class_from_name  class_from_name;
    t_method_from_name method_from_name;
    t_runtime_invoke   runtime_invoke;
    t_class_get_type   class_get_type;
    t_type_get_object  type_get_object;
    t_array_length     array_length;
    int                ready;
} mcx_il2cpp_t;

static mcx_il2cpp_t g_cpp;

static inline int mcx_il2cpp_bind(void) {
    if (g_cpp.ready) return 1;
    g_cpp.domain_get       = (t_domain_get)       dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
    g_cpp.thread_attach    = (t_thread_attach)    dlsym(RTLD_DEFAULT, "il2cpp_thread_attach");
    g_cpp.assembly_open    = (t_assembly_open)     dlsym(RTLD_DEFAULT, "il2cpp_domain_assembly_open");
    g_cpp.assembly_image   = (t_assembly_image)    dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
    g_cpp.class_from_name  = (t_class_from_name)   dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
    g_cpp.method_from_name = (t_method_from_name)  dlsym(RTLD_DEFAULT, "il2cpp_class_get_method_from_name");
    g_cpp.runtime_invoke   = (t_runtime_invoke)    dlsym(RTLD_DEFAULT, "il2cpp_runtime_invoke");
    g_cpp.class_get_type   = (t_class_get_type)    dlsym(RTLD_DEFAULT, "il2cpp_class_get_type");
    g_cpp.type_get_object  = (t_type_get_object)   dlsym(RTLD_DEFAULT, "il2cpp_type_get_object");
    g_cpp.array_length     = (t_array_length)      dlsym(RTLD_DEFAULT, "il2cpp_array_length");
    g_cpp.ready = (g_cpp.domain_get && g_cpp.thread_attach && g_cpp.assembly_open &&
                   g_cpp.assembly_image && g_cpp.class_from_name &&
                   g_cpp.method_from_name && g_cpp.runtime_invoke) ? 1 : 0;
    return g_cpp.ready;
}

// Returns the il2cpp domain once the runtime has finished booting, else NULL.
static inline Il2CppDomain* mcx_domain(void) {
    if (!mcx_il2cpp_bind()) return NULL;
    return g_cpp.domain_get();
}

static inline const Il2CppImage* mcx_image(Il2CppDomain* dom, const char* name) {
    if (!dom) return NULL;
    const Il2CppAssembly* a = g_cpp.assembly_open(dom, name);
    if (!a) return NULL;
    return g_cpp.assembly_image(a);
}

static inline Il2CppClass* mcx_class(const Il2CppImage* img, const char* ns, const char* name) {
    if (!img) return NULL;
    return g_cpp.class_from_name(img, ns, name);
}

// Try a method with a small range of argument counts (il2cpp needs exact argc).
static inline const MethodInfo* mcx_method(Il2CppClass* klass, const char* name, int argc_lo, int argc_hi) {
    if (!klass) return NULL;
    for (int a = argc_lo; a <= argc_hi; a++) {
        const MethodInfo* m = g_cpp.method_from_name(klass, name, a);
        if (m) return m;
    }
    return NULL;
}

// Invoke; returns 1 on clean call (no managed exception), 0 otherwise.
static inline int mcx_invoke(const MethodInfo* m, void* obj, void** params, Il2CppObject** out) {
    if (!m) return 0;
    Il2CppException* exc = NULL;
    Il2CppObject* r = g_cpp.runtime_invoke(m, obj, params, &exc);
    if (out) *out = r;
    return exc ? 0 : 1;
}

// Raw entry point of a managed method (MethodInfo field 0 == Il2CppMethodPointer).
static inline void* mcx_method_ptr(const MethodInfo* m) {
    return m ? *(void* const*)m : NULL;
}

// System.Type object for a class (for Resources.FindObjectsOfTypeAll(Type)).
static inline Il2CppObject* mcx_type_object(Il2CppClass* klass) {
    if (!klass || !g_cpp.class_get_type || !g_cpp.type_get_object) return NULL;
    const void* t = g_cpp.class_get_type(klass);
    if (!t) return NULL;
    return g_cpp.type_get_object(t);
}

// il2cpp managed array: object header 16 + bounds 8 + max_length 8, vector at 0x20.
#define MCX_ARRAY_VECTOR_OFFSET 0x20
static inline uint32_t mcx_array_count(Il2CppObject* arr) {
    if (!arr) return 0;
    if (g_cpp.array_length) return g_cpp.array_length(arr);
    return (uint32_t)*(uintptr_t*)((char*)arr + 0x18);   // max_length fallback
}
static inline void** mcx_array_items(Il2CppObject* arr) {
    if (!arr) return NULL;
    return (void**)((char*)arr + MCX_ARRAY_VECTOR_OFFSET);
}
