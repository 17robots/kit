# kit

Shared code for the 17robots tools ([dam](https://github.com/17robots/dam),
[desk](https://github.com/17robots/desk), [dial](https://github.com/17robots/dial),
[door](https://github.com/17robots/door), [draw](https://github.com/17robots/draw)):
`<tool> self-update`, its build scripts, and the release workflows.

## The Dyn package: `dyn/kit`

Add it to the tool's `dyn.dcf` and run `dyn get`:

```dcf
dependencies {
  kit { git = "https://github.com/17robots/kit", rev = v0.1.2, dir = dyn/kit }
}
```

`dyn get` copies the package into `deps/kit` and pins it in `dyn.lock`. Import it by path:

```dyn
use kit "../deps/kit"

return kit.run_self_update(arena, "17robots/desk", "desk", core.desk_version(), rest,
  "Restart running desk servers and agents to pick up the new binary.")
```

| File | What |
| --- | --- |
| `self_update.dyn` | `run_self_update` (the whole subcommand), `self_update`, `self_update_compare`, `self_update_latest`, `self_executable`, `self_update_manager` |
| `self_update.sh` | the download, verify and swap step, embedded with `#load` |
| `scripts/arm64_sysroot.sh` | builds a Debian 12 arm64 sysroot for `dyn build --target aarch64-linux`; prints the `DYN_LIBRARY_PATH` |
| `scripts/self_update_e2e.sh` | `bash deps/kit/scripts/self_update_e2e.sh build/<tool>`: installs the newest published release over a copy of the binary |
| `VERSION` | this kit release |

The scripts ride in the package so a tool's checkout has them at the version its
`dyn.lock` pins; run them with `bash`, since `dyn get` does not keep the executable bit.

## Reusable workflows

A tool's `.github/workflows/release.yml` keeps its triggers and calls kit's:

```yaml
name: release
on:
  push:
    tags: ["v*"]
  workflow_dispatch:
permissions:
  contents: write
jobs:
  release:
    uses: 17robots/kit/.github/workflows/release.yml@v0.1.2
    with:
      tool: desk
      dyn_version: 0.1.0-preview.72
      dcf_version: 0.15.0
```

It builds linux-x86_64, macos-aarch64 and linux-aarch64 (cross-compiled against the arm64
sysroot from the caller's `deps/kit`), checks the binary reports `core/VERSION` (and the tag
matches it), runs the smoke scripts on linux-x86_64 and on real arm64 hardware, and on a
`v*` tag publishes the archives with `SHA256SUMS.txt`. The inputs cover what differs between
the tools; [`release.yml`](.github/workflows/release.yml) documents each one:
`binaries`, `smoke`, `files`, `docs`, `apt_packages`, `brew_packages`,
`arm64_runtime_packages`, `macos_cross`, `sbom`, `sbom_license`, `kit_dir`.

`retry-release.yml` re-runs release jobs that never got a runner:

```yaml
name: retry-release
on:
  workflow_run:
    workflows: [release]
    types: [completed]
permissions:
  actions: write
jobs:
  retry:
    uses: 17robots/kit/.github/workflows/retry-release.yml@v0.1.2
```

## Releasing kit

Bump `dyn/kit/VERSION`, commit, tag `vX.Y.Z` (CI checks the tag matches), then in each tool
move the `rev` in `dyn.dcf` and the `@vX.Y.Z` in its workflows, and run `dyn get`.

## Development

`just verify` runs `dyn check`, `dyn vet`, `dyn fmt --check`, the tests (plain,
`--check-memory`, `--race`), shellcheck and actionlint, as CI does. `mise.toml` pins Dyn
and both linters; the justfile runs them through `mise exec`.

## License

MIT; see [LICENSE](LICENSE).
