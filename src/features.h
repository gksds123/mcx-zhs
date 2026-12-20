// features.h — mcx feature engine (FPS unlock + defog) public surface.
#pragma once
#ifdef __cplusplus
extern "C" {
#endif

// Starts the background resolver/apply thread. Safe to call once, early.
void mcx_features_start(void);

// Defog (SightSystem) toggle.
void mcx_set_defog(int on);
int  mcx_get_defog(void);

// FPS unlock toggle + target.
void mcx_set_fps_on(int on);
int  mcx_get_fps_on(void);
void mcx_set_fps_target(int fps);
int  mcx_get_fps_target(void);

// Human-readable one-line status for the overlay (resolution state).
const char* mcx_status(void);

#ifdef __cplusplus
}
#endif
