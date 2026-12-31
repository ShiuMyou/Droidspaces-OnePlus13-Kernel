# OnePlus 13 Droidspaces kernel build

This repository builds the OnePlus 13 kernel source at Linux 6.6.118 with the GKI options listed in the [Droidspaces kernel guide](https://github.com/ravindu644/Droidspaces-OSS/blob/main/Documentation/Kernel-Configuration.md).

GitHub Actions checks out the OnePlus 13 source at the OnePlus 13 6.6.118 commit (`e1b346b6b4f4096eb342ae3684838a942fd6f6c4`), applies the patches in `patches/`, enables the guide's GKI options, checks the resulting configuration, and builds `Image.lz4` with LLVM. Patch `001` adjusts the documented SYSVIPC kABI change to fit OnePlus's additional `SLIM_SCHED` entries in `task_struct`. Patch `002` redirects the vendor `oplus_bsp_sched_assist.ko` `update_ddl_hit_history()` at module load time to a built-in bounds-checked implementation, preventing an out-of-bounds `ddl_sdata[PID_MAX_DEFAULT]` access (and UBSAN panic) when a task PID is at least `PID_MAX_DEFAULT`. The guide's `CONFIG_CFS_BANDWIDTH` and `CONFIG_CGROUP_PIDS` settings remain disabled to preserve the GKI ABI.

Run a build from the **Actions** tab with **Build OnePlus 13 Droidspaces kernel** → **Run workflow**. Pushes to `main` that change the build files also start a build. The resulting workflow artifact contains `Image.lz4`, `kernel.config`, and `build-info.txt`.

`Image.lz4` is a generic arm64 kernel image. It is not a flashable `boot.img` and does not include a device specific ramdisk, vendor modules, or packaging.

The project includes a kernel patch derived from Droidspaces and builds source from OnePlusOSS. See both upstream repositories for licenses and notices.
