# GNU awk Bazel mirror

This repository vendors GNU awk 5.4.0 with the Bazel Central Registry
`gawk@5.4.0.bcr.1` module, overlays and patches. It lets consumers pin a GitHub
commit instead of fetching the GNU archive during builds.

## Provenance

- Source: `https://mirror.bazel.build/ftp.gnu.org/gnu/gawk/gawk-5.4.0.tar.xz`
- Source SRI: `sha256-PdQw8M07RCjGw/avwCG5zTwfjJP3pojcJoykKKkLSsE=`
- BCR revision: `f977ed7e9dfe59a5ad14d2b9c63ba9b218e97b55`
- Registry directory: `modules/gawk/5.4.0.bcr.1`
- [Pinned registry source description](https://github.com/bazelbuild/bazel-central-registry/blob/f977ed7e9dfe59a5ad14d2b9c63ba9b218e97b55/modules/gawk/5.4.0.bcr.1/source.json)

Import the archive with `gawk-5.4.0/` stripped, copy the registry `MODULE.bazel`
and every `overlay/` file to the source root, then apply the three registry
patches with strip level 0. Verify the archive, overlays and patches against the
registry integrity values. Then reapply the local changes below; build overlays
are otherwise unchanged from the registry.

The only module change is raising `rules_cc_autoconf` from 0.13.2 to 0.24.0,
which includes [the upstream missing-iterator-header fix](https://github.com/periareon/rules_cc_autoconf/commit/b8a37ef8ae20fa55b09ce9c563fa5317d1541f2f).
Without it the autoconf helper fails to compile with AGI's libc++ toolchain
(`std::back_inserter` is undeclared). No consumer-side toolchain or compiler-flag
override is needed.

The local source patch in `vms/vms_printf.c` reserves space for the terminating
NUL when copying a format string and keeps its length as `size_t`. The upstream
allocation was one byte too short for every nonempty format string. This wrapper
is OpenVMS-specific and is not compiled into AGI's Linux binaries.

Run `sh vms/printf_test.sh` on a Unix host with an AddressSanitizer-capable C
compiler (`CC`, default `cc`) to check the real wrapper's copying and formatting.
The test supplies host libc headers for OpenVMS's synthetic header paths; it does
not validate native OpenVMS compilation. It reproduces a heap-buffer-overflow
without the allocation fix.

The BCR build supports the full `//:gawk` executable, the bootstrap
`//:gawk_minimal` executable, extension targets, and upstream tests under `//test`.
The `.bcr.1` revision adds the bundled regex support dependencies needed for musl
compilation. See upstream `NEWS` for language and runtime changes in 5.4.0.
