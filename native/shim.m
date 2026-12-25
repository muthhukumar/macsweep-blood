#import <Foundation/Foundation.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/attr.h>
#include <sys/mount.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>
#include "shim.h"

static NSString *str(const uint8_t *p, size_t n) {
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding];
}

static int64_t put(NSString *s, uint8_t *out, size_t cap) {
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    if (!d || d.length > cap) return 0;
    memcpy(out, d.bytes, d.length);
    return (int64_t)d.length;
}

int64_t ms_trash(const uint8_t *path, size_t path_len, uint8_t *out, size_t out_len) {
    @autoreleasepool {
        NSString *p = str(path, path_len);
        if (!p) return -put(@"Unreadable name", out, out_len);
        NSURL *went = nil;
        NSError *err = nil;
        if ([[NSFileManager defaultManager] trashItemAtURL:[NSURL fileURLWithPath:p] resultingItemURL:&went error:&err])
            return put(went.path ?: @"?", out, out_len);
        NSError *under = err.userInfo[NSUnderlyingErrorKey];
        NSString *why = err.localizedFailureReason ?: err.localizedDescription ?: @"Unknown error";
        if (err.code == NSFileWriteNoPermissionError || under.code == EPERM || under.code == EACCES)
            why = @"No permission. Grant Full Disk Access or check the owner.";
        int64_t n = put(why, out, out_len);
        return n > 0 ? -n : -1;
    }
}

uint64_t ms_clone_id(const uint8_t *path, size_t path_len) {
    char c[4096];
    if (path_len >= sizeof c) return 0;
    memcpy(c, path, path_len);
    c[path_len] = 0;
    struct attrlist al = {.bitmapcount = ATTR_BIT_MAP_COUNT, .commonattr = ATTR_CMN_RETURNED_ATTRS, .forkattr = ATTR_CMNEXT_CLONEID};
    struct __attribute__((packed, aligned(4))) { uint32_t len; attribute_set_t got; uint64_t id; } b = {0};
    if (getattrlist(c, &al, &b, sizeof b, FSOPT_NOFOLLOW | FSOPT_ATTR_CMN_EXTENDED) != 0) return 0;
    return (b.got.forkattr & ATTR_CMNEXT_CLONEID) ? b.id : 0;
}

uint64_t ms_capacity(uint32_t which) {
    struct statfs s;
    if (statfs("/", &s) != 0) return 0;
    return (uint64_t)s.f_bsize * (which == 0 ? s.f_blocks : s.f_bavail);
}

// Only Apple's own folders: touching another app's data shows a separate macOS prompt.
uint32_t ms_full_disk_access(void) {
    static const char *const probes[] = {"Library/Application Support/com.apple.TCC/TCC.db", "Library/Mail", "Library/Safari",
        "Library/Messages", "Library/Cookies", "Library/Application Support/Knowledge", "Library/Suggestions"};
    const char *home = getenv("HOME");
    if (!home) return 0;
    for (size_t i = 0; i < sizeof probes / sizeof *probes; i++) {
        char p[2048];
        struct stat st;
        snprintf(p, sizeof p, "%s/%s", home, probes[i]);
        if (lstat(p, &st) != 0) {
            if (errno == EPERM || errno == EACCES) return 0;
            continue;
        }
        int fd = open(p, O_RDONLY);
        if (fd < 0) {
            if (errno == EPERM || errno == EACCES) return 0;
            continue;
        }
        if (S_ISDIR(st.st_mode)) {
            DIR *d = fdopendir(fd);
            errno = 0;
            struct dirent *e = d ? readdir(d) : NULL;
            int denied = !e && errno != 0;
            if (d) closedir(d); else close(fd);
            return denied ? 0 : 1;
        }
        close(fd);
        return 1;
    }
    return 0;
}

uint32_t ms_never_download(void) {
    return setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_PROCESS, IOPOL_MATERIALIZE_DATALESS_FILES_OFF) == 0;
}

void ms_outlive_reader(void) { signal(SIGPIPE, SIG_IGN); }

int64_t ms_bundle(const uint8_t *path, size_t path_len, uint32_t which, uint8_t *out, size_t out_len) {
    @autoreleasepool {
        NSString *p = str(path, path_len);
        if (!p) return 0;
        NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:[p stringByAppendingPathComponent:@"Contents/Info.plist"]];
        id v = which == 0 ? (d[@"CFBundleDisplayName"] ?: d[@"CFBundleName"]) : which == 1 ? d[@"CFBundleIdentifier"] : d[@"CFBundleShortVersionString"];
        return [v isKindOfClass:NSString.class] ? put(v, out, out_len) : 0;
    }
}
