/**
 * WinFsp-only helpers (LXFS_WINFSP). Dokan builds use fuse_win.h + CRT stat.
 */
#if defined(LXFS_WINFSP)

#include "fuse_dfs.h"
#include <errno.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>

int lxfs_stat_path(const char *path, struct FUSE_STAT *st)
{
	struct _stat64 sb;

	if (_stat64(path, &sb) != 0)
		return -1;

	memset(st, 0, sizeof(*st));
	st->st_mode = (fuse_mode_t)sb.st_mode;
	st->st_size = sb.st_size;
	st->st_atim.tv_sec = sb.st_atime;
	st->st_atim.tv_nsec = 0;
	st->st_mtim.tv_sec = sb.st_mtime;
	st->st_mtim.tv_nsec = 0;
	st->st_ctim.tv_sec = sb.st_ctime;
	st->st_ctim.tv_nsec = 0;
	st->st_nlink = 1;
	return 0;
}

#endif
