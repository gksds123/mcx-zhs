// overlay.h — tiny draggable on-screen panel (2 features: defog + FPS).
#pragma once
#ifdef __cplusplus
extern "C" {
#endif
// Builds and shows the overlay on the key window. Must run on the main thread.
void mcx_overlay_show(void);
#ifdef __cplusplus
}
#endif
