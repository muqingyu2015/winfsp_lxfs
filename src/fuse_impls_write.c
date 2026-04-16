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

#include "fuse_connect.h"
#include "fuse_dfs.h"
#include "fuse_impls.h"
#include "fuse_file_handle.h"

int dfs_write(const char *path, const char *buf, size_t size,
    FUSE_OFF_T offset, struct fuse_file_info *fi)
{

	long long start = GetTickCount();

  // retrieve dfs specific data
  dfs_context *dfs = (dfs_context*)fuse_get_context()->private_data;
  int ret = 0;
  // check params and the context var


  dfs_fh *fh = (dfs_fh*)fi->fh;

  hdfsFile file_handle = (hdfsFile)fh->hdfsFH;

  //
  // Critical section - make the sanity check (tell to see the writes are sequential) and the actual write 
  // (no returns until end)
  //
  EnterCriticalSection(&fh->mutex);

  tSize length = 0;
  hdfsFS fs = hdfsConnGetFs(fh->conn);


    length = hdfsWrite(fs, file_handle, offset, buf, size);

    if (length <= 0) {

      if (errno == 0 || errno == EINTERNAL) {
        ret = -EIO;
      } else {
        ret = -errno;
      }
    } 

  //
  // Critical section end 
  //

  LeaveCriticalSection(&fh->mutex);


  long long end = GetTickCount();
  long diff = end - start;
  if (diff > 50)
  {
	  fprintf(stderr, "lxfscall dfs_write %s %d %d sz:%d \n", path, diff,ret ,length);
  }
  return ret == 0 ? size : ret;
}
