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

#include "posix_util.h"
#if defined(LXFS_WINFSP)
#include "fuse_dfs.h"
#include <sys/stat.h>
#else
#include "fuse_win.h"
#endif

#include "dirent.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <limits.h>


static int gTempdirNonce = 0;

int recursiveDeleteContents(const char* path)
{
    int ret;
    DIR* dp;
    struct dirent* de;
    char tmp[PATH_MAX];

    dp = opendir(path);
    if (!dp) {
        ret = -errno;
        fprintf(stderr, "recursiveDelete(%s) failed with error %d\n", path, ret);
        return ret;
    }
    while (1) {
        de = readdir(dp);
        if (!de) {
            ret = 0;
            break;
        }
        if ((de->d_name[0] == '.') && (de->d_name[1] == '\0'))
            continue;
        if ((de->d_name[0] == '.') && (de->d_name[1] == '.') &&
            (de->d_name[2] == '\0'))
            continue;
        snprintf(tmp, sizeof(tmp), "%s/%s", path, de->d_name);
        ret = recursiveDelete(tmp);
        if (ret)
            break;
    }
    if (closedir(dp)) {
        ret = -errno;
        fprintf(stderr, "recursiveDelete(%s): closedir failed with "
            "error %d\n", path, ret);
        return ret;
    }
    return ret;
}

/*
 * Simple recursive delete implementation.
 * It could be optimized, but there is no need at the moment.
 * TODO: use fstat, etc.
 */
int recursiveDelete(const char* path)
{
    int ret;
    struct FUSE_STAT stBuf;

#if defined(LXFS_WINFSP)
    ret = lxfs_stat_path(path, &stBuf);
#else
    ret = stat(path, &stBuf);
#endif
    if (ret != 0) {
        ret = -errno;
        fprintf(stderr, "recursiveDelete(%s): stat failed with "
            "error %d\n", path, ret);
        return ret;
    }
    if (S_ISDIR(stBuf.st_mode)) {
        ret = recursiveDeleteContents(path);
        if (ret)
            return ret;
        ret = rmdir(path);
        if (ret) {
            ret = errno;
            fprintf(stderr, "recursiveDelete(%s): rmdir failed with error %d\n",
                path, ret);
            return ret;
        }
    }
    else {
        ret = unlink(path);
        if (ret) {
            ret = -errno;
            fprintf(stderr, "recursiveDelete(%s): unlink failed with "
                "error %d\n", path, ret);
            return ret;
        }
    }
    return 0;
}


