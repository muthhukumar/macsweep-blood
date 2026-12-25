#pragma once
#include <stddef.h>
#include <stdint.h>
// Moves `path` to the Trash. Writes where it went (or why it failed) to `out`.
// Returns the byte count written, negative when the move failed.
int64_t ms_trash(const uint8_t *path, size_t path_len, uint8_t *out, size_t out_len);
// APFS clone id: files cloned from each other share it. 0 when there is none.
uint64_t ms_clone_id(const uint8_t *path, size_t path_len);
// Bytes on the volume that holds `/`: which = 0 total, 1 available.
uint64_t ms_capacity(uint32_t which);
// 1 when a protected Apple folder can be read, i.e. Full Disk Access is on.
uint32_t ms_full_disk_access(void);
// A sweep must finish even if the window that reads its progress is gone.
void ms_outlive_reader(void);
// Files that live only in iCloud fail to read (EDEADLK) instead of being downloaded, which can
// block forever. 1 when the policy is on.
uint32_t ms_never_download(void);
// CFBundle facts: which = 0 display name, 1 identifier, 2 version. Returns bytes written.
int64_t ms_bundle(const uint8_t *path, size_t path_len, uint32_t which, uint8_t *out, size_t out_len);
