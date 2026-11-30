// frame_limiter — DYLD-injected frame-rate limiter for Universal macOS (arm64 + x86_64)
// Metal and OpenGL games.
//
// Hooks:
//   - Metal:  -[CAMetalLayer nextDrawable]
//   - OpenGL: -[NSOpenGLContext flushBuffer] + guarded CGLFlushDrawable fallback
//
// Paces the render loop with mach_wait_until (zero busy-wait), supports live reload of
// both foreground FPS (~/.framelimiter.fps) and background FPS (~/.framelimiter.bgfps),
// and drops to 10 FPS (when enabled) whenever the game is minimized or on another Space.
//
// Compiled without ARC (Universal arm64 + x86_64).

#define GL_SILENCE_DEPRECATION 1
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <mach/mach_time.h>
#import <os/log.h>
#import <OpenGL/OpenGL.h>

#include <stdatomic.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <pthread.h>
#include <pthread/qos.h>
#include <sys/stat.h>
#include <time.h>

#define FL_MAX_FPS 1000

// ---- Configuration (atomics written by watcher thread / AppKit observers) ----
static atomic_int  g_target_fps  = 0;   // desired foreground cap; <= 0 disables pacing
static atomic_int  g_bg_fps      = 10;  // desired background cap; <= 0 disables bg throttle
static atomic_int  g_refresh     = 60;  // display refresh (Hz)
static atomic_int  g_background  = 0;   // 1 while app is inactive, minimized, or occluded
static atomic_int  g_backend     = 0;   // 0 = none yet, 1 = metal, 2 = opengl
static atomic_int  g_limiter_active = 0; // 1 once FRAME_LIMIT_FPS is configured
static __thread int g_in_nsopengl_flush = 0; // prevents double-pacing NSOpenGLContext -> CGLFlushDrawable

static int         g_log             = 0;
static int         g_qos             = 1;
static int         g_vsync           = -1;  // -1 = auto, 0 = force off, 1 = force on
static int         g_nap_suppression = 0;
static int         g_refresh_auto    = 0;

static char        g_ctrl_path[1024]     = {0};
static char        g_bg_ctrl_path[1024]  = {0};
static char        g_log_file_path[1024] = {0};
static char        g_status_path[1024]   = {0};
static char        g_game_app[1024]      = {0};

static mach_timebase_info_data_t g_tb;
static IMP g_orig_next_drawable   = NULL;
static IMP g_orig_gl_flush_buffer = NULL;
static id  g_activity             = nil;

static void log_line(const char *fmt, ...) {
    char buf[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof buf, fmt, ap);
    va_end(ap);
    fprintf(stderr, "[framelimiter] %s\n", buf);
    fflush(stderr);
    os_log(OS_LOG_DEFAULT, "[framelimiter] %{public}s", buf);

    if (g_log_file_path[0] != '\0') {
        FILE *f = fopen(g_log_file_path, "a");
        if (f) {
            fprintf(f, "[framelimiter] %s\n", buf);
            fclose(f);
        }
    }
}

static inline uint64_t ns_to_mach(uint64_t ns) {
    return ns * (uint64_t)g_tb.denom / (uint64_t)g_tb.numer;
}

static inline uint64_t mach_to_ns(uint64_t m) {
    return m * (uint64_t)g_tb.numer / (uint64_t)g_tb.denom;
}

// ---- Thread-safe frame rate pacer ----
static pthread_mutex_t g_pace_mutex = PTHREAD_MUTEX_INITIALIZER;
static uint64_t g_next_deadline = 0;

static void pace(int fps) {
    if (fps <= 0) return;
    uint64_t period = ns_to_mach(1000000000ull / (uint64_t)fps);
    uint64_t now = mach_absolute_time();
    uint64_t slot = 0;

    pthread_mutex_lock(&g_pace_mutex);
    if (g_next_deadline == 0) {
        g_next_deadline = now + period;
        slot = now;
    } else {
        if (g_next_deadline < now) {
            g_next_deadline = now;
        }
        slot = g_next_deadline;
        g_next_deadline += period;
    }
    pthread_mutex_unlock(&g_pace_mutex);

    if (slot > now) {
        mach_wait_until(slot);
    }
}

// ---- Status heartbeat ----
static pthread_mutex_t g_status_mutex = PTHREAD_MUTEX_INITIALIZER;
static _Atomic long    g_last_status_write_ts = 0;
static double          g_last_measured_fps = 0.0;

// Pass measured_fps < 0.0 to preserve the last recorded measured_fps.
static void write_status_file(double measured_fps) {
    if (g_status_path[0] == '\0') return;
    pthread_mutex_lock(&g_status_mutex);
    if (measured_fps < 0.0) {
        measured_fps = g_last_measured_fps;
    } else {
        g_last_measured_fps = measured_fps;
    }
    char tmp[1100];
    snprintf(tmp, sizeof tmp, "%s.tmp.%d", g_status_path, (int)getpid());
    FILE *f = fopen(tmp, "w");
    if (!f) {
        pthread_mutex_unlock(&g_status_mutex);
        return;
    }

    int fg      = atomic_load_explicit(&g_target_fps, memory_order_relaxed);
    int bg_cap  = atomic_load_explicit(&g_bg_fps, memory_order_relaxed);
    int bg      = atomic_load_explicit(&g_background, memory_order_relaxed);
    int refresh = atomic_load_explicit(&g_refresh, memory_order_relaxed);
    int backend = atomic_load_explicit(&g_backend, memory_order_relaxed);
    int eff     = (bg_cap > 0 && bg) ? bg_cap : fg;
    const char *bname = (backend == 1) ? "metal" : (backend == 2) ? "opengl" : "unknown";
    long now_ts = (long)time(NULL);

    fprintf(f,
            "pid=%d\ntarget=%d\nfg_target=%d\nmeasured_fps=%.1f\n"
            "background=%d\nbg_fps=%d\nrefresh=%d\nvsync_mode=%d\nbackend=%s\napp=%s\nts=%ld\n",
            (int)getpid(), eff, fg, measured_fps,
            bg, bg_cap, refresh, g_vsync, bname, g_game_app, now_ts);
    fclose(f);
    if (rename(tmp, g_status_path) == 0) {
        atomic_store_explicit(&g_last_status_write_ts, now_ts, memory_order_relaxed);
    }
    pthread_mutex_unlock(&g_status_mutex);
}

// ---- Census & primary-surface selection (shared by Metal and OpenGL) ----
#define MAX_CENSUS_ENTRIES 32
struct CensusEntry {
    void *surface;
    uint64_t thread_id;
    double width;
    double height;
    uint32_t call_count;
    int original_vsync; // Metal only: -1 unset, 0 or 1
    int applied_vsync;  // Metal only: -1 unset, 0 or 1
    int qos_set;
};

static struct CensusEntry g_census[MAX_CENSUS_ENTRIES];
static int g_census_count = 0;
static pthread_mutex_t g_census_mutex = PTHREAD_MUTEX_INITIALIZER;

static uint64_t g_last_census_time = 0;
static void *g_primary_surface = NULL;

struct UniqueSurface {
    void *surface;
    uint32_t total_calls;
};

// Records one frame call, updates the 1-second census + status heartbeat, sets QoS once
// per thread, and outputs whether this surface is the primary one (plus Metal vsync cache).
static int record_surface_call(void *surface_ptr, double width, double height,
                               int backend_id, int *out_orig_vsync, int *out_appl_vsync) {
    uint64_t tid = 0;
    pthread_threadid_np(pthread_self(), &tid);

    int orig_vsync = -1;
    int appl_vsync = -1;
    int need_qos = 0;
    int do_status = 0;
    double st_measured = 0.0;
    int is_primary = 0;

    atomic_store_explicit(&g_backend, backend_id, memory_order_relaxed);

    pthread_mutex_lock(&g_census_mutex);

    struct CensusEntry *entry = NULL;
    BOOL seen_surface = NO;
    BOOL seen_thread = NO;

    for (int i = 0; i < g_census_count; i++) {
        if (g_census[i].surface == surface_ptr) {
            seen_surface = YES;
            if (g_census[i].thread_id == tid) {
                entry = &g_census[i];
            }
        }
        if (g_census[i].thread_id == tid) {
            seen_thread = YES;
        }
    }

    if (!seen_surface) {
        log_line("new %s surface observed: %p size=%.0fx%.0f",
                 (backend_id == 1) ? "metal" : "opengl",
                 surface_ptr, width, height);
    }
    if (!seen_thread) {
        log_line("new render thread observed: %llu", tid);
    }

    if (entry) {
        entry->call_count++;
    } else if (g_census_count < MAX_CENSUS_ENTRIES) {
        entry = &g_census[g_census_count++];
        entry->surface = surface_ptr;
        entry->thread_id = tid;
        entry->width = width;
        entry->height = height;
        entry->call_count = 1;
        entry->original_vsync = -1;
        entry->applied_vsync = -1;
        entry->qos_set = 0;
    }

    if (entry) {
        if (!entry->qos_set) {
            entry->qos_set = 1;
            need_qos = 1;
        }
        orig_vsync = entry->original_vsync;
        appl_vsync = entry->applied_vsync;
    }

    if (g_primary_surface == NULL) {
        g_primary_surface = surface_ptr;
    }

    uint64_t now = mach_absolute_time();
    if (g_last_census_time == 0) {
        g_last_census_time = now;
    }
    uint64_t elapsed_ns = mach_to_ns(now - g_last_census_time);
    if (elapsed_ns >= 1000000000ull) {
        struct UniqueSurface unique[MAX_CENSUS_ENTRIES];
        int unique_count = 0;

        for (int i = 0; i < g_census_count; i++) {
            void *s = g_census[i].surface;
            int found_idx = -1;
            for (int j = 0; j < unique_count; j++) {
                if (unique[j].surface == s) {
                    found_idx = j;
                    break;
                }
            }
            if (found_idx >= 0) {
                unique[found_idx].total_calls += g_census[i].call_count;
            } else {
                unique[unique_count++] = (struct UniqueSurface){ s, g_census[i].call_count };
            }
        }

        void *best = NULL;
        uint32_t max_calls = 0;
        for (int i = 0; i < unique_count; i++) {
            if (unique[i].total_calls > max_calls) {
                max_calls = unique[i].total_calls;
                best = unique[i].surface;
            }
        }
        if (best != NULL) {
            g_primary_surface = best;
        }

        do_status = 1;
        st_measured = (double)max_calls * 1e9 / (double)elapsed_ns;

        if (g_log) {
            log_line("census (%s): target=%d bg=%d primary=%p fps=%.1f",
                     (backend_id == 1) ? "metal" : "opengl",
                     atomic_load_explicit(&g_target_fps, memory_order_relaxed),
                     atomic_load_explicit(&g_background, memory_order_relaxed),
                     g_primary_surface,
                     st_measured);
        }

        int w = 0;
        for (int i = 0; i < g_census_count; i++) {
            if (g_census[i].call_count > 0) {
                if (w != i) g_census[w] = g_census[i];
                g_census[w].call_count = 0;
                w++;
            }
        }
        g_census_count = w;
        g_last_census_time = now;
    }

    is_primary = (g_primary_surface == surface_ptr);
    pthread_mutex_unlock(&g_census_mutex);

    if (do_status) write_status_file(st_measured);

    if (need_qos && g_qos) {
        pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
        log_line("set QoS User Interactive for thread %llu", tid);
    }

    if (out_orig_vsync) *out_orig_vsync = orig_vsync;
    if (out_appl_vsync) *out_appl_vsync = appl_vsync;
    return is_primary;
}

static void reset_census_window(void) {
    pthread_mutex_lock(&g_census_mutex);
    for (int i = 0; i < g_census_count; i++) {
        g_census[i].call_count = 0;
    }
    g_last_census_time = mach_absolute_time();
    pthread_mutex_unlock(&g_census_mutex);
}

static inline int effective_target_fps(void) {
    int fg = atomic_load_explicit(&g_target_fps, memory_order_relaxed);
    int bg_cap = atomic_load_explicit(&g_bg_fps, memory_order_relaxed);
    int bg = atomic_load_explicit(&g_background, memory_order_relaxed);
    return (bg_cap > 0 && bg) ? bg_cap : fg;
}

// ---- Metal hook: -[CAMetalLayer nextDrawable] ----
static id hooked_next_drawable(id self, SEL _cmd) {
    CAMetalLayer *layer = (CAMetalLayer *)self;
    CGSize sz = layer.drawableSize;
    void *layer_ptr = (void *)layer;

    int orig_vsync = -1;
    int appl_vsync = -1;
    int is_primary = record_surface_call(layer_ptr, sz.width, sz.height, 1,
                                         &orig_vsync, &appl_vsync);

    if (orig_vsync < 0) {
        orig_vsync = layer.displaySyncEnabled ? 1 : 0;
        pthread_mutex_lock(&g_census_mutex);
        for (int i = 0; i < g_census_count; i++) {
            if (g_census[i].surface == layer_ptr) {
                g_census[i].original_vsync = orig_vsync;
            }
        }
        pthread_mutex_unlock(&g_census_mutex);
    }

    int target  = effective_target_fps();
    int refresh = atomic_load_explicit(&g_refresh, memory_order_relaxed);
    int desired = orig_vsync;
    if (g_vsync == 0) {
        desired = 0;
    } else if (g_vsync == 1) {
        desired = 1;
    } else {
        desired = (target > refresh) ? 0 : orig_vsync;
    }

    if (desired != appl_vsync) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        layer.displaySyncEnabled = desired ? YES : NO;
        [CATransaction commit];

        pthread_mutex_lock(&g_census_mutex);
        for (int i = 0; i < g_census_count; i++) {
            if (g_census[i].surface == layer_ptr) {
                g_census[i].applied_vsync = desired;
            }
        }
        pthread_mutex_unlock(&g_census_mutex);

        log_line("displaySyncEnabled=%d (target=%d refresh=%d original=%d)",
                 desired, target, refresh, orig_vsync);
    }

    if (is_primary && target > 0) {
        pace(target);
    }

    return ((id (*)(id, SEL))g_orig_next_drawable)(self, _cmd);
}

// ---- OpenGL hook: -[NSOpenGLContext flushBuffer] + guarded CGLFlushDrawable ----
static void hooked_gl_flush_buffer(id self, SEL _cmd) {
    void *ctx_ptr = (void *)self;
    int is_primary = record_surface_call(ctx_ptr, 0.0, 0.0, 2, NULL, NULL);

    int target = effective_target_fps();
    if (is_primary && target > 0) {
        pace(target);
    }

    g_in_nsopengl_flush++;
    ((void (*)(id, SEL))g_orig_gl_flush_buffer)(self, _cmd);
    g_in_nsopengl_flush--;
}

#define DYLD_INTERPOSE(_replacement, _replacee) \
    __attribute__((used)) static struct { const void *replacement; const void *replacee; } _interpose_##_replacee \
    __attribute__((section("__DATA,__interpose"))) = { (const void *)(unsigned long)&_replacement, (const void *)(unsigned long)&_replacee };

static CGLError fl_CGLFlushDrawable(CGLContextObj ctx) {
    if (atomic_load_explicit(&g_limiter_active, memory_order_relaxed) && !g_in_nsopengl_flush && ctx != NULL) {
        int is_primary = record_surface_call((void *)ctx, 0.0, 0.0, 2, NULL, NULL);
        int target = effective_target_fps();
        if (is_primary && target > 0) {
            pace(target);
        }
    }
    return CGLFlushDrawable(ctx);
}
DYLD_INTERPOSE(fl_CGLFlushDrawable, CGLFlushDrawable)

// ---- Live control file watcher (foreground FPS + background FPS) ----
static void *watcher_main(void *arg) {
    (void)arg;
    struct timespec last_fg = {0, 0};
    struct timespec last_bg = {0, 0};

    for (;;) {
        struct stat st;
        if (g_ctrl_path[0] != '\0' && stat(g_ctrl_path, &st) == 0 &&
            (st.st_mtimespec.tv_sec != last_fg.tv_sec ||
             st.st_mtimespec.tv_nsec != last_fg.tv_nsec)) {
            last_fg = st.st_mtimespec;
            FILE *f = fopen(g_ctrl_path, "r");
            if (f) {
                int v = -1;
                if (fscanf(f, "%d", &v) == 1 && v >= 0) {
                    if (v > FL_MAX_FPS) v = FL_MAX_FPS;
                    atomic_store_explicit(&g_target_fps, v, memory_order_relaxed);
                    log_line("live reload target=%d", v);
                }
                fclose(f);
            }
        }

        if (g_bg_ctrl_path[0] != '\0' && stat(g_bg_ctrl_path, &st) == 0 &&
            (st.st_mtimespec.tv_sec != last_bg.tv_sec ||
             st.st_mtimespec.tv_nsec != last_bg.tv_nsec)) {
            last_bg = st.st_mtimespec;
            FILE *f = fopen(g_bg_ctrl_path, "r");
            if (f) {
                int v = -1;
                if (fscanf(f, "%d", &v) == 1 && v >= 0) {
                    if (v > FL_MAX_FPS) v = FL_MAX_FPS;
                    atomic_store_explicit(&g_bg_fps, v, memory_order_relaxed);
                    log_line("live reload bg_fps=%d", v);
                }
                fclose(f);
            }
        }

        if (atomic_load_explicit(&g_backend, memory_order_relaxed) != 0) {
            long now_ts = (long)time(NULL);
            long last_ts = atomic_load_explicit(&g_last_status_write_ts, memory_order_relaxed);
            if (last_ts > 0 && (now_ts - last_ts) >= 3) {
                int bg = atomic_load_explicit(&g_background, memory_order_relaxed);
                int eff = effective_target_fps();
                write_status_file((bg && eff > 0) ? (double)eff : 0.0);
            }
        }

        usleep(250000); // 250 ms
    }
    return NULL;
}

// ---- Occlusion / background-state detection ----
static BOOL g_obs_app_active  = YES;
static BOOL g_obs_win_visible = YES;
static id   g_obs_tokens[3]   = { nil, nil, nil };

static BOOL any_window_visible(void) {
    NSArray *wins = [NSApp windows];
    if (wins.count == 0) return YES;
    for (NSWindow *w in wins) {
        if ([w occlusionState] & NSWindowOcclusionStateVisible) return YES;
    }
    return NO;
}

static void apply_background_state(void) {
    BOOL bg  = (!g_obs_app_active) || (!g_obs_win_visible);
    int  was = atomic_load_explicit(&g_background, memory_order_relaxed);
    atomic_store_explicit(&g_background, bg ? 1 : 0, memory_order_relaxed);
    if ((bg ? 1 : 0) == was) return;

    if (g_nap_suppression) {
        if (bg) {
            if (g_activity) {
                [[NSProcessInfo processInfo] endActivity:g_activity];
                [g_activity release];
                g_activity = nil;
            }
        } else if (!g_activity) {
            g_activity = [[[NSProcessInfo processInfo]
                beginActivityWithOptions:(NSActivityUserInitiated | NSActivityLatencyCritical)
                                  reason:@"frame_limiter pacing"] retain];
        }
    }
    log_line("background=%d (app_active=%d win_visible=%d bg_fps=%d)",
             bg, g_obs_app_active, g_obs_win_visible,
             atomic_load_explicit(&g_bg_fps, memory_order_relaxed));

    if (atomic_load_explicit(&g_backend, memory_order_relaxed) != 0) {
        reset_census_window();
        int eff = effective_target_fps();
        write_status_file((eff > 0) ? (double)eff : -1.0);
    }
}

static void install_occlusion_observers(void) {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    NSOperationQueue *mq = [NSOperationQueue mainQueue];

    g_obs_app_active  = [NSApp isActive] ? YES : NO;
    g_obs_win_visible = any_window_visible();
    atomic_store_explicit(&g_background,
        ((!g_obs_app_active) || (!g_obs_win_visible)) ? 1 : 0, memory_order_relaxed);

    id t1 = [nc addObserverForName:NSApplicationDidResignActiveNotification
                            object:nil queue:mq usingBlock:^(NSNotification *n) {
        (void)n; g_obs_app_active = NO; apply_background_state();
    }];
    id t2 = [nc addObserverForName:NSApplicationDidBecomeActiveNotification
                            object:nil queue:mq usingBlock:^(NSNotification *n) {
        (void)n; g_obs_app_active = YES; apply_background_state();
    }];
    id t3 = [nc addObserverForName:NSWindowDidChangeOcclusionStateNotification
                            object:nil queue:mq usingBlock:^(NSNotification *n) {
        (void)n; g_obs_win_visible = any_window_visible(); apply_background_state();
    }];
    g_obs_tokens[0] = [t1 retain];
    g_obs_tokens[1] = [t2 retain];
    g_obs_tokens[2] = [t3 retain];

    log_line("occlusion observers installed (bg_fps=%d app_active=%d win_visible=%d)",
             atomic_load_explicit(&g_bg_fps, memory_order_relaxed),
             g_obs_app_active, g_obs_win_visible);
}

// ---- Display refresh tracking ----
static id g_screen_obs = nil;

static int detect_refresh_hz(void) {
    NSScreen *s = [NSScreen mainScreen];
    if (s && [s respondsToSelector:@selector(maximumFramesPerSecond)]) {
        NSInteger m = [s maximumFramesPerSecond];
        if (m > 0) return (int)m;
    }
    return 0;
}

static void refresh_from_main_screen(void) {
    if (!g_refresh_auto) return;
    int hz = detect_refresh_hz();
    if (hz <= 0) return;
    int prev = atomic_load_explicit(&g_refresh, memory_order_relaxed);
    if (hz != prev) {
        atomic_store_explicit(&g_refresh, hz, memory_order_relaxed);
        log_line("display refresh -> %d Hz (was %d)", hz, prev);
    }
}

static void install_display_observer(void) {
    refresh_from_main_screen();
    id t = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSApplicationDidChangeScreenParametersNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *n) { (void)n; refresh_from_main_screen(); }];
    g_screen_obs = [t retain];
}

__attribute__((constructor))
static void framelimiter_init(void) {
    const char *lf = getenv("FRAME_LIMIT_LOGFILE");
    if (lf) {
        strlcpy(g_log_file_path, lf, sizeof g_log_file_path);
    }
    const char *ga = getenv("FRAME_LIMIT_GAME_APP");
    if (ga) {
        strlcpy(g_game_app, ga, sizeof g_game_app);
    }

    const char *fps = getenv("FRAME_LIMIT_FPS");
    if (!fps) return; // clean no-op when unset

    const char *owner = getenv("FRAME_LIMIT_OWNER_PID");
    int is_main = !(owner && *owner) || atoi(owner) == (int)getpid();

    int target = atoi(fps);
    if (target < 0) target = 0;
    if (target > FL_MAX_FPS) target = FL_MAX_FPS;

    mach_timebase_info(&g_tb);
    g_log = getenv("FRAME_LIMIT_LOG") ? atoi(getenv("FRAME_LIMIT_LOG")) : 0;
    if (getenv("FRAME_LIMIT_QOS")) g_qos = atoi(getenv("FRAME_LIMIT_QOS"));

    const char *renv = getenv("FRAME_LIMIT_REFRESH");
    if (renv) {
        atomic_store(&g_refresh, atoi(renv));
    } else {
        g_refresh_auto = 1;
    }

    if (getenv("FRAME_LIMIT_VSYNC")) g_vsync = atoi(getenv("FRAME_LIMIT_VSYNC"));
    if (getenv("FRAME_LIMIT_BG_FPS")) {
        int bg = atoi(getenv("FRAME_LIMIT_BG_FPS"));
        if (bg < 0) bg = 0;
        if (bg > FL_MAX_FPS) bg = FL_MAX_FPS;
        atomic_store(&g_bg_fps, bg);
    }

    const char *home = getenv("HOME");
    const char *cf = getenv("FRAME_LIMIT_FILE");
    if (cf) {
        strlcpy(g_ctrl_path, cf, sizeof g_ctrl_path);
    } else if (home) {
        snprintf(g_ctrl_path, sizeof g_ctrl_path, "%s/.framelimiter.fps", home);
    } else {
        snprintf(g_ctrl_path, sizeof g_ctrl_path, "/tmp/.framelimiter.fps");
    }

    const char *bgf = getenv("FRAME_LIMIT_BG_FILE");
    if (bgf) {
        strlcpy(g_bg_ctrl_path, bgf, sizeof g_bg_ctrl_path);
    } else if (home) {
        snprintf(g_bg_ctrl_path, sizeof g_bg_ctrl_path, "%s/.framelimiter.bgfps", home);
    } else {
        snprintf(g_bg_ctrl_path, sizeof g_bg_ctrl_path, "/tmp/.framelimiter.bgfps");
    }

    const char *sf = getenv("FRAME_LIMIT_STATUS_FILE");
    if (sf) {
        strlcpy(g_status_path, sf, sizeof g_status_path);
    } else if (home) {
        snprintf(g_status_path, sizeof g_status_path, "%s/.framelimiter.status", home);
    } else {
        snprintf(g_status_path, sizeof g_status_path, "/tmp/.framelimiter.status");
    }

    atomic_store(&g_target_fps, target);
    atomic_store(&g_limiter_active, 1);

    int hooks_installed = 0;

    // 1. Metal hook
    Class metalCls = objc_getClass("CAMetalLayer");
    if (metalCls) {
        Method m = class_getInstanceMethod(metalCls, sel_registerName("nextDrawable"));
        if (m) {
            g_orig_next_drawable = method_getImplementation(m);
            method_setImplementation(m, (IMP)hooked_next_drawable);
            hooks_installed |= 1;
        }
    }

    // 2. OpenGL hook
    Class glCls = objc_getClass("NSOpenGLContext");
    if (glCls) {
        Method m = class_getInstanceMethod(glCls, sel_registerName("flushBuffer"));
        if (m) {
            g_orig_gl_flush_buffer = method_getImplementation(m);
            method_setImplementation(m, (IMP)hooked_gl_flush_buffer);
            hooks_installed |= 2;
        }
    }

    if (!hooks_installed) {
        log_line("neither CAMetalLayer nor NSOpenGLContext found — disabled");
        return;
    }

    if (is_main && (!getenv("FRAME_LIMIT_NONAP") || atoi(getenv("FRAME_LIMIT_NONAP")) != 0)) {
        g_nap_suppression = 1;
        g_activity = [[[NSProcessInfo processInfo]
            beginActivityWithOptions:(NSActivityUserInitiated | NSActivityLatencyCritical)
                              reason:@"frame_limiter pacing"] retain];
    }

    if (is_main) {
        pthread_t th;
        int rc = pthread_create(&th, NULL, watcher_main, NULL);
        if (rc == 0) pthread_detach(th);
        else log_line("watcher thread failed to start (rc=%d)", rc);

        dispatch_async(dispatch_get_main_queue(), ^{
            if (g_refresh_auto) install_display_observer();
            install_occlusion_observers();
        });
    }

#if defined(__aarch64__) || defined(__arm64__)
    const char *arch_name = "arm64";
#elif defined(__x86_64__)
    const char *arch_name = "x86_64";
#else
    const char *arch_name = "unknown";
#endif
    log_line("loaded (%s) hooks=%s%s target=%d bg_fps=%d refresh=%d ctrl=%s main=%d",
             arch_name,
             (hooks_installed & 1) ? "metal" : "",
             (hooks_installed == 3) ? "+opengl" : ((hooks_installed & 2) ? "opengl" : ""),
             target,
             atomic_load(&g_bg_fps),
             atomic_load(&g_refresh),
             g_ctrl_path,
             is_main);
}
