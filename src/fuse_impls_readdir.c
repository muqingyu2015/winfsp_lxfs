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

#include "fuse_dfs.h"
#include "fuse_impls.h"
#include "fuse_stat_struct.h"
#include "fuse_connect.h"

int dfs_readdir(const char *path, void *buf, fuse_fill_dir_t filler,
    FUSE_OFF_T offset, struct fuse_file_info *fi)
{

	long long start = GetTickCount();

  int ret;
  struct hdfsConn *conn = NULL;
  hdfsFS fs;
  dfs_context *dfs = (dfs_context*)fuse_get_context()->private_data;




  ret = fuseConnectAsThreadUid(&conn);
  if (ret) {
    fprintf(stderr, "fuseConnectAsThreadUid: failed to open a libhdfs "
            "connection!  error %d.\n", ret);
    ret = -EIO;
    goto cleanup;
  }
  fs = hdfsConnGetFs(conn);

  // Read dirents. Calling a variant that just returns the final path
  // component (HDFS-975) would save us from parsing it out below.
  int numEntries = 0;
  hdfsFileInfo *info = hdfsListDirectory(fs, path, &numEntries);

  if (numEntries > 0)
  {
	  // NULL means either the directory doesn't exist or maybe IO error.
	  if (NULL == info) {
		  ret = (errno > 0) ? -errno : -ENOENT;
		  goto cleanup;
	  }

	  int i;
	  for (i = 0; i < numEntries; i++) {
		  if (NULL == info[i].mName) {
			  continue;
		  }

		  struct FUSE_STAT st;
		  fill_stat_structure(&info[i], &st);

		  // Find the final path component
		  const char *str = strrchr(info[i].mName, '/');
		  if (NULL == str) {
			  continue;
		  }
		  str++;

		  // pack this entry into the fuse buffer
		  int res = 0;
		  if ((res = filler(buf, str, &st, 0)) != 0) {
		  }
	  }

	  // free the info pointers
	  hdfsFreeFileInfo(info, numEntries);
  }
  



  ret = 0;

cleanup:
  if (conn) {
    hdfsConnRelease(conn);
  }

  long long end = GetTickCount();
  long diff = end - start;
  if (diff >= 50)
  {
	  fprintf(stderr, "lxfscall dfs_readdir %s %d %d \n", path, diff,ret);
  }
  return ret;
}
