# winfsp_lxfs

在 Windows 上通过 **WinFsp + libhdfs(JNI)** 挂载 HDFS 的用户态文件系统工具。  
项目产物是 `lxfs.exe`，可把 `hdfs://<namenode>:1212/` 挂载到 Windows 盘符（如 `M:`）。

---

## 功能简介

- 基于 WinFsp 的 FUSE 兼容层实现 HDFS 挂载
- 支持常见文件操作：`getattr / readdir / open / read / write / mkdir / rename / unlink / truncate / chmod / chown / statfs / symlink`
- 通过 JNI 调用 Hadoop Java API（`libhdfs` 风格实现）
- 提供 Windows 批处理脚本用于构建、挂载、卸载和 GUI 启动

---

## 项目结构

```text
.
├─src/                      # C 源码（FUSE 操作、HDFS JNI、连接管理等）
├─mount/
│  ├─mount.bat              # 挂载脚本
│  ├─umount.bat             # 卸载脚本
│  ├─win64_start.cmd        # Java GUI 启动脚本
│  └─conf/log4j2.xml        # Java 侧日志配置
├─build_release_x64.bat     # 推荐构建脚本（VS2017/2019/2022）
├─build_vs2017_release_x64.bat
├─winfsp_lxfs.vcxproj
└─winfsp_lxfs.sln
