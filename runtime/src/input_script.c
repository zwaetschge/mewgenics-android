/*
 * input_script.c - scripted input for unattended host/device runs.
 *
 * W64_INPUT="3:key:Return,6.5:click:640:360,9:move:100:200,12:key:Escape"
 * times in seconds since the first frame; click/move in window coordinates.
 */
#include "w64.h"
#include <SDL3/SDL.h>

typedef struct { double t; int kind; char key[32]; float x, y; int done; } ev_t;
static ev_t g_ev[256];
static int g_nev = -1;

static void parse(void)
{
    g_nev = 0;
    const char *s = getenv("W64_INPUT");
    if (!s) return;
    char *d = strdup(s), *save = NULL;
    for (char *t = strtok_r(d, ",", &save); t && g_nev < 256; t = strtok_r(NULL, ",", &save)) {
        ev_t *e = &g_ev[g_nev];
        char kind[16] = { 0 };
        memset(e, 0, sizeof *e);
        if (sscanf(t, "%lf:%15[^:]:%31[^,]", &e->t, kind, e->key) < 2) continue;
        if (!strcmp(kind, "key")) e->kind = 1;
        else if (!strcmp(kind, "click")) { e->kind = 2; sscanf(e->key, "%f:%f", &e->x, &e->y); }
        else if (!strcmp(kind, "move")) { e->kind = 3; sscanf(e->key, "%f:%f", &e->x, &e->y); }
        else if (!strcmp(kind, "rclick")) { e->kind = 4; sscanf(e->key, "%f:%f", &e->x, &e->y); }
        else if (!strcmp(kind, "tap")) { e->kind = 5; sscanf(e->key, "%f:%f", &e->x, &e->y); }
        else if (!strcmp(kind, "tap2")) { e->kind = 6; sscanf(e->key, "%f:%f", &e->x, &e->y); }
        else continue;
        g_nev++;
    }
    free(d);
}

static void push_key(SDL_Window *w, const char *name, int down)
{
    SDL_Keycode k = SDL_GetKeyFromName(name);
    SDL_Event e;
    memset(&e, 0, sizeof e);
    e.type = down ? SDL_EVENT_KEY_DOWN : SDL_EVENT_KEY_UP;
    e.key.timestamp = SDL_GetTicksNS();
    e.key.windowID = SDL_GetWindowID(w);
    e.key.key = k;
    e.key.scancode = SDL_GetScancodeFromKey(k, NULL);
    e.key.down = down;
    SDL_PushEvent(&e);
}

static void push_mouse(SDL_Window *w, float x, float y, int button, int down)
{
    SDL_Event e;
    memset(&e, 0, sizeof e);
    SDL_WarpMouseInWindow(w, x, y);
    e.type = SDL_EVENT_MOUSE_MOTION;
    e.motion.timestamp = SDL_GetTicksNS();
    e.motion.windowID = SDL_GetWindowID(w);
    e.motion.x = x; e.motion.y = y;
    SDL_PushEvent(&e);
    if (!button) return;
    memset(&e, 0, sizeof e);
    e.type = down ? SDL_EVENT_MOUSE_BUTTON_DOWN : SDL_EVENT_MOUSE_BUTTON_UP;
    e.button.timestamp = SDL_GetTicksNS();
    e.button.windowID = SDL_GetWindowID(w);
    e.button.button = (Uint8)button;
    e.button.down = down;
    e.button.clicks = 1;
    e.button.x = x; e.button.y = y;
    SDL_PushEvent(&e);
}

/* what SDL on Android produces for a finger: FINGER_* plus synthetic touch-mouse events */
static void push_finger(SDL_Window *w, int id, float x, float y, int down)
{
    int ww = 1, wh = 1;
    SDL_GetWindowSize(w, &ww, &wh);
    SDL_Event e;
    memset(&e, 0, sizeof e);
    e.type = down ? SDL_EVENT_FINGER_DOWN : SDL_EVENT_FINGER_UP;
    e.tfinger.timestamp = SDL_GetTicksNS();
    e.tfinger.touchID = 1; e.tfinger.fingerID = (SDL_FingerID)id;
    e.tfinger.x = x / (float)ww; e.tfinger.y = y / (float)wh;
    e.tfinger.windowID = SDL_GetWindowID(w);
    SDL_PushEvent(&e);
}
static void push_touch_mouse(SDL_Window *w, float x, float y, int down)
{
    SDL_Event e;
    SDL_WarpMouseInWindow(w, x, y);     /* Android's touch-mouse emulation moves SDL's mouse state too */
    memset(&e, 0, sizeof e);
    e.type = SDL_EVENT_MOUSE_MOTION;
    e.motion.timestamp = SDL_GetTicksNS(); e.motion.windowID = SDL_GetWindowID(w);
    e.motion.which = SDL_TOUCH_MOUSEID; e.motion.x = x; e.motion.y = y;
    if (down) SDL_PushEvent(&e);
    memset(&e, 0, sizeof e);
    e.type = down ? SDL_EVENT_MOUSE_BUTTON_DOWN : SDL_EVENT_MOUSE_BUTTON_UP;
    e.button.timestamp = SDL_GetTicksNS(); e.button.windowID = SDL_GetWindowID(w);
    e.button.which = SDL_TOUCH_MOUSEID; e.button.button = SDL_BUTTON_LEFT; e.button.down = down;
    e.button.clicks = 1; e.button.x = x; e.button.y = y;
    SDL_PushEvent(&e);
}

void w64_input_tick(SDL_Window *w, uint64_t frame, double secs)
{
    (void)frame;
    if (g_nev < 0) parse();
    for (int i = 0; i < g_nev; i++) {
        ev_t *e = &g_ev[i];
        if (e->done >= 2 || secs < e->t) continue;
        if (e->done == 0) {
            w64_log("[input] %.1fs %s %s", secs, e->kind == 1 ? "key" : e->kind == 3 ? "move" : "click", e->key);
            if (e->kind == 1) push_key(w, e->key, 1);
            else if (e->kind == 5) { push_finger(w, 1, e->x, e->y, 1); push_touch_mouse(w, e->x, e->y, 1); }
            else if (e->kind == 6) { push_finger(w, 1, e->x, e->y, 1); push_touch_mouse(w, e->x, e->y, 1); push_finger(w, 2, e->x + 80, e->y, 1); }
            else if (e->kind == 2) push_mouse(w, e->x, e->y, SDL_BUTTON_LEFT, 1);
            else if (e->kind == 4) push_mouse(w, e->x, e->y, SDL_BUTTON_RIGHT, 1);
            else { push_mouse(w, e->x, e->y, 0, 0); e->done = 2; continue; }
            e->done = 1;
        } else if (secs >= e->t + 0.12) {
            if (e->kind == 1) push_key(w, e->key, 0);
            else if (e->kind == 5) { push_finger(w, 1, e->x, e->y, 0); push_touch_mouse(w, e->x, e->y, 0); }
            else if (e->kind == 6) { push_finger(w, 2, e->x + 80, e->y, 0); push_finger(w, 1, e->x, e->y, 0); push_touch_mouse(w, e->x, e->y, 0); }
            else push_mouse(w, e->x, e->y, e->kind == 4 ? SDL_BUTTON_RIGHT : SDL_BUTTON_LEFT, 0);
            e->done = 2;
        }
    }
}
