/**
 * Licensed to the Apache Software Foundation (ASF) under one
 * or more contributor license agreements.  See the NOTICE file
 * distributed with this work for additional information
 * regarding copyright ownership.  The ASF licenses this file
 * to you under the Apache License, Version 2.0 (the
 * "License"); you may not use this file except in compliance
 * with the License.  You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#ifndef __FUSE_DFS_H__
#define __FUSE_DFS_H__

#ifndef FUSE_USE_VERSION
#if defined(LXFS_WINFSP)
/* WinFsp FUSE is libfuse-2.9–compatible; see cpp_project/winfsp_lxfs */
#define FUSE_USE_VERSION 29
#else
#define FUSE_USE_VERSION 26
#endif
#endif

#include <stdio.h>
#include <string.h>
#include <errno.h>

#if defined(_WIN32)
#include <stdarg.h>
#define LOG_INFO 6
#define LOG_DEBUG 7
#define LOG_ERR 3
static __inline void syslog(int pri, const char *fmt, ...)
{
	va_list ap;
	(void)pri;
	va_start(ap, fmt);
	vfprintf(stderr, fmt, ap);
	va_end(ap);
}
#else
#include <syslog.h>
#endif

#include <fuse.h>

#if defined(LXFS_WINFSP)
#define FUSE_STAT fuse_stat
#define FUSE_OFF_T fuse_off_t
typedef fuse_dev_t dev_t;
#if !defined(_MODE_T_DEFINED)
typedef fuse_mode_t mode_t;
#define _MODE_T_DEFINED
#endif
#ifndef uid_t
typedef fuse_uid_t uid_t;
#endif
#ifndef gid_t
typedef fuse_gid_t gid_t;
#endif
#define LXFS_STATVFS_STRUCT struct fuse_statvfs
#define LXFS_UTIMBUF_STRUCT struct fuse_timespec
#else
#define LXFS_STATVFS_STRUCT struct statvfs
#define LXFS_UTIMBUF_STRUCT struct timespec
#endif

#if defined(LXFS_WINFSP)
int lxfs_stat_path(const char *path, struct FUSE_STAT *st);
#endif

 //
 // Check if a path is in the mount option supplied protected paths.
 //
int is_protected(const char* path);
 int execute_lxfs(int argc, char* argv[]);

#undef INFO
#define INFO(_fmt, ...) {                       \
  fprintf(stdout, "INFO %s:%d " _fmt "\n",      \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
  syslog(LOG_INFO, "INFO %s:%d " _fmt "\n",     \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
}

#undef DEBUG
#define DEBUG(_fmt, ...) {                      \
  fprintf(stdout, "DEBUG %s:%d " _fmt "\n",     \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
  syslog(LOG_DEBUG, "DEBUG %s:%d " _fmt "\n",   \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
}

#undef ERROR
#define ERROR(_fmt, ...) {                      \
  fprintf(stderr, "ERROR %s:%d " _fmt "\n",     \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
  syslog(LOG_ERR, "ERROR %s:%d " _fmt "\n",     \
          __FILE__, __LINE__, ## __VA_ARGS__);  \
}

//#define DOTRACE
#ifdef DOTRACE
#define TRACE(x) {        \
    DEBUG("TRACE %s", x); \
}

#define TRACE1(x,y) {             \
    DEBUG("TRACE %s %s\n", x, y); \
}
#else
#define TRACE(x) ; 
#define TRACE1(x,y) ; 
#endif

#endif // __FUSE_DFS_H__
