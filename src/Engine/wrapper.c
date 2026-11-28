#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
#include <limits.h>
#include <string.h>
#include <pwd.h>
#include <mach-o/dyld.h>

#ifndef DEFAULT_FPS
#define DEFAULT_FPS "60"
#endif

__attribute__((used)) static const char kFLWrapperMarker[] = "FRAMELIMITER_WRAPPER_UNIVERSAL_v2";

static uint64_t fnv1a_64(const char *s) {
    uint64_t h = 14695981039346656037ULL;
    while (*s) {
        h ^= (uint8_t)(*s++);
        h *= 1099511628211ULL;
    }
    return h;
}

static void derive_app_bundle_path(const char *exe_path, char *out, size_t out_sz) {
    strlcpy(out, exe_path, out_sz);
    char *marker = strstr(out, "/Contents/MacOS/");
    if (marker) {
        *marker = '\0';
    }
}

static void write_small_file(const char *path, const char *val) {
    FILE *f = fopen(path, "w");
    if (f) {
        fprintf(f, "%s\n", val);
        fclose(f);
    }
}

int main(int argc, char *argv[]) {
    (void)argc;
    const char *home = getenv("HOME");
    if (!home || !*home) {
        struct passwd *pw = getpwuid(getuid());
        home = pw ? pw->pw_dir : "/tmp";
    }

    char path[PATH_MAX];
    uint32_t size = sizeof(path);
    if (_NSGetExecutablePath(path, &size) != 0) {
        fprintf(stderr, "Error: path buffer too small\n");
        return 1;
    }

    char abs_path[PATH_MAX];
    if (realpath(path, abs_path) == NULL) {
        strlcpy(abs_path, path, sizeof(abs_path));
    }

    char app_path[PATH_MAX];
    derive_app_bundle_path(abs_path, app_path, sizeof(app_path));

    char dylib_path[PATH_MAX];
    char fps_file[PATH_MAX];
    char bgfps_file[PATH_MAX];
    char log_file[PATH_MAX];
    char status_file[PATH_MAX];
    char hud_file[PATH_MAX];
    char game_conf[PATH_MAX];

    snprintf(dylib_path,  sizeof(dylib_path),  "%s/.framelimiter/frame_limiter.dylib", home);
    snprintf(fps_file,    sizeof(fps_file),    "%s/.framelimiter.fps", home);
    snprintf(bgfps_file,  sizeof(bgfps_file),  "%s/.framelimiter.bgfps", home);
    snprintf(log_file,    sizeof(log_file),    "%s/.framelimiter.log", home);
    snprintf(status_file, sizeof(status_file), "%s/.framelimiter.status", home);
    snprintf(hud_file,    sizeof(hud_file),    "%s/.framelimiter.hud", home);
    snprintf(game_conf,   sizeof(game_conf),   "%s/.framelimiter/configs/%016llx.conf",
             home, (unsigned long long)fnv1a_64(app_path));

    char fps_val[16];
    char bgfps_val[16];
    char hud_val[4];
    strlcpy(fps_val,   DEFAULT_FPS, sizeof(fps_val));
    strlcpy(bgfps_val, "10",        sizeof(bgfps_val));
    strlcpy(hud_val,   "0",         sizeof(hud_val));

    // Prefer per-game saved settings if present; otherwise fall back to global files.
    FILE *cf = fopen(game_conf, "r");
    if (cf) {
        char line[128];
        while (fgets(line, sizeof(line), cf)) {
            int v = -1;
            if (sscanf(line, "fps=%d", &v) == 1 && v >= 0) {
                snprintf(fps_val, sizeof(fps_val), "%d", v);
            } else if (sscanf(line, "bgfps=%d", &v) == 1 && v >= 0) {
                snprintf(bgfps_val, sizeof(bgfps_val), "%d", v);
            } else if (sscanf(line, "hud=%d", &v) == 1 && (v == 0 || v == 1)) {
                snprintf(hud_val, sizeof(hud_val), "%d", v);
            }
        }
        fclose(cf);
        // Sync runtime control files so the dylib watcher & UI start aligned.
        write_small_file(fps_file, fps_val);
        write_small_file(bgfps_file, bgfps_val);
        write_small_file(hud_file, hud_val);
    } else {
        FILE *ff = fopen(fps_file, "r");
        if (ff) {
            int v = -1;
            if (fscanf(ff, "%d", &v) == 1 && v >= 0) {
                snprintf(fps_val, sizeof(fps_val), "%d", v);
            }
            fclose(ff);
        }
        FILE *bf = fopen(bgfps_file, "r");
        if (bf) {
            int v = -1;
            if (fscanf(bf, "%d", &v) == 1 && v >= 0) {
                snprintf(bgfps_val, sizeof(bgfps_val), "%d", v);
            }
            fclose(bf);
        }
        FILE *hf = fopen(hud_file, "r");
        if (hf) {
            int ch = fgetc(hf);
            if (ch == '1') strlcpy(hud_val, "1", sizeof(hud_val));
            fclose(hf);
        }
    }

    int mypid = (int)getpid();
    char owner_pid[16];
    snprintf(owner_pid, sizeof(owner_pid), "%d", mypid);

    char open_cmd[192];
    snprintf(open_cmd, sizeof(open_cmd),
             "open -g -b com.valekshub.framelimiterv --args --auto --gamepid %d >/dev/null 2>&1", mypid);
    int rc_open = system(open_cmd);
    (void)rc_open;

    setenv("FRAME_LIMIT_OWNER_PID", owner_pid, 1);
    setenv("FRAME_LIMIT_GAME_APP", app_path, 1);

    const char *existing_dyld = getenv("DYLD_INSERT_LIBRARIES");
    if (existing_dyld && existing_dyld[0] != '\0') {
        if (strstr(existing_dyld, dylib_path) == NULL) {
            char combined[PATH_MAX * 2];
            snprintf(combined, sizeof(combined), "%s:%s", existing_dyld, dylib_path);
            setenv("DYLD_INSERT_LIBRARIES", combined, 1);
        }
    } else {
        setenv("DYLD_INSERT_LIBRARIES", dylib_path, 1);
    }

    setenv("FRAME_LIMIT_FPS", fps_val, 1);
    setenv("FRAME_LIMIT_FILE", fps_file, 1);
    setenv("FRAME_LIMIT_BG_FPS", bgfps_val, 1);
    setenv("FRAME_LIMIT_BG_FILE", bgfps_file, 1);
    setenv("FRAME_LIMIT_LOGFILE", log_file, 1);
    setenv("FRAME_LIMIT_STATUS_FILE", status_file, 1);
    setenv("FRAME_LIMIT_LOG", "1", 1);
    setenv("MTL_HUD_ENABLED", hud_val, 0);

    char target_path[PATH_MAX];
    snprintf(target_path, sizeof(target_path), "%s.real", abs_path);

    execv(target_path, argv);
    perror("execv failed");
    return 1;
}
