# kit

Shared code for the 17robots tools ([dam](https://github.com/17robots/dam),
[desk](https://github.com/17robots/desk), [dial](https://github.com/17robots/dial),
[door](https://github.com/17robots/door), [draw](https://github.com/17robots/draw),
[deck](https://github.com/17robots/deck)): `<tool> self-update`, its build scripts, the
release workflows, and release signing.

## The Dyn package: `dyn/kit`

Add it to the tool's `dyn.dcf` and run `dyn get`:

```dcf
dependencies {
  kit { git = "https://github.com/17robots/kit", rev = v0.2.0, dir = dyn/kit }
}
```

`dyn get` copies the package into `deps/kit` and pins it in `dyn.lock`. Import it by path:

```dyn
use kit "../deps/kit"

// The first desk release with a signed SHA256SUMS.txt: it and every later release must
// carry a valid signature; older ones install with a warning.
const MinSigned: str = "0.27.1"

return kit.run_self_update(arena, "17robots/desk", "desk", core.desk_version(), MinSigned, rest,
  "Restart running desk servers and agents to pick up the new binary.")
```

| File | What |
| --- | --- |
| `self_update.dyn` | `run_self_update` (the whole subcommand), `self_update`, `self_update_compare`, `self_update_latest`, `self_executable`, `self_update_manager` |
| `self_update.sh` | the download, checksum and swap step, embedded with `#load` |
| `release_signature.dyn` | checks `SHA256SUMS.txt.minisig` natively (Ed25519, BLAKE2b): `release_trust`, `release_signature_verify`, `release_keys`, `release_sums_lookup` |
| `release_keys.txt` | the public keys trusted to sign releases, embedded with `#load` |
| `scripts/release_sign.sh` | signs and verifies with OpenSSL 3 (`public-key`, `key-id`, `sign`, `verify`); the release workflow signs with it |
| `scripts/install_verify.sh` | the release check the tools' `install.sh` carry a copy of (minisign or OpenSSL 3, else SHA-256 only, with a warning) |
| `scripts/arm64_sysroot.sh` | builds a Debian 12 arm64 sysroot for `dyn build --target aarch64-linux`; prints the `DYN_LIBRARY_PATH` |
| `scripts/self_update_signed_e2e.sh` | offline end-to-end test of `self-update` with signed, unsigned and tampered releases (kit's own CI) |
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
# A called workflow cannot widen its caller's token: grant what publishing needs.
permissions:
  contents: write      # create the release
  id-token: write      # Sigstore certificate for the build provenance attestations
  attestations: write  # store the attestations
jobs:
  release:
    uses: 17robots/kit/.github/workflows/release.yml@v0.2.0
    secrets:
      RELEASE_SIGNING_KEY: ${{ secrets.RELEASE_SIGNING_KEY }}
    with:
      tool: desk
      dyn_version: 0.1.0-preview.72
      dcf_version: 0.15.0
```

It builds linux-x86_64, macos-aarch64 and linux-aarch64 (cross-compiled against the arm64
sysroot from the caller's `deps/kit`), checks the binary reports `core/VERSION` (and the tag
matches it), runs the smoke scripts on linux-x86_64 and on real arm64 hardware, and on a
`v*` tag publishes the archives with `SHA256SUMS.txt`, signs `SHA256SUMS.txt` into
`SHA256SUMS.txt.minisig`, and attests build provenance for every archive and
`SHA256SUMS.txt` (and, with `sbom: true`, attests the CycloneDX SBOM for the archives).
Without the `id-token` and `attestations` permissions the run is rejected before it starts.
The inputs cover what differs between the tools; [`release.yml`](.github/workflows/release.yml)
documents each one: `binaries`, `smoke`, `files`, `docs`, `apt_packages`, `brew_packages`,
`arm64_runtime_packages`, `macos_cross`, `sbom`, `sbom_license`, `kit_dir`, `sign`.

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
    uses: 17robots/kit/.github/workflows/retry-release.yml@v0.1.3
```

## Release signing

Two independent layers protect a release.

**GitHub artifact attestations.** The publish job attests SLSA build provenance for each
archive and for `SHA256SUMS.txt` (`actions/attest-build-provenance`), signed by Sigstore
with the identity of kit's reusable workflow. Check one with the GitHub CLI; since the
attestation comes from a reusable workflow, name it as the signer:

```sh
gh attestation verify desk-0.28.0-linux-x86_64.tar.gz -R 17robots/desk \
  --signer-workflow 17robots/kit/.github/workflows/release.yml
```

mise's `github:` backend checks these attestations on install by itself (its
`github_attestations` setting, on by default) and records them in `mise.lock`.

**Ed25519 signatures the tools check themselves.** `SHA256SUMS.txt.minisig` is a
[minisign](https://jedisct1.github.io/minisign/) signature: prehashed Ed25519 (`ED`: over the
BLAKE2b-512 of the file) with a signed trusted comment
`timestamp:<unix>\tfile:SHA256SUMS.txt\tprehashed\trelease:<owner>/<tool>@v<version>`. The
release field binds the signature to one tool and version. A key id is the first 8 bytes of
SHA-256 over the raw public key, shown as minisign shows ids (`13081604649E754A`).

- `<tool> self-update` downloads `SHA256SUMS.txt` and the signature, checks it natively
  against the keys in `release_keys.txt` (compiled in), and only then takes the archive's
  checksum from it. A signature that is there must verify. A release at or after the tool's
  `min_signed` version (the argument to `run_self_update`) without one is refused; an older
  one installs with a warning, so explicit downgrades to old releases keep working.
- The tools' `install.sh` carry `scripts/install_verify.sh`: they check the signature with
  `minisign` or OpenSSL 3 when either is installed, and otherwise warn and check SHA-256 only.
- `ROBOTS17_INSECURE_SKIP_SIGNATURE=1` skips the signature check in both, with a loud
  warning, for emergencies (a lost key, a release signed by a key an old binary does not
  know). The archive is still checked against `SHA256SUMS.txt`.

Check a release by hand with minisign, or with kit's script and OpenSSL 3:

```sh
minisign -Vm SHA256SUMS.txt -P RWRKdZ5kBBYIE4uzvPmLWJJbB97SPP7NxGiTYpUy3BJaouSl7H5vx/ix
bash dyn/kit/scripts/release_sign.sh verify RWRKdZ5kBBYIE4uzvPmLWJJbB97SPP7NxGiTYpUy3BJaouSl7H5vx/ix \
  SHA256SUMS.txt SHA256SUMS.txt.minisig
sha256sum -c --ignore-missing SHA256SUMS.txt
```

**Signing.** The publish job writes the `RELEASE_SIGNING_KEY` secret (an Ed25519 private key,
PKCS#8 PEM) to a 0600 file, refuses a key that is not in the caller's
`deps/kit/release_keys.txt`, signs with `scripts/release_sign.sh`, verifies the result and
removes the key. It never prints the key. A tag without the secret fails; `sign: false`
publishes unsigned (emergencies only; the tools then refuse that release).

**Rotating the key.**

1. Generate a key (`openssl genpkey -algorithm ed25519 -out key.pem`; keep it 0600, offline),
   and add `bash dyn/kit/scripts/release_sign.sh public-key key.pem` as a new line of
   `release_keys.txt` and of `KIT_RELEASE_KEYS` in `scripts/install_verify.sh` (the tests
   check they match). Release kit, then every tool (still signed by the old key), and copy
   the new `install_verify.sh` block into their `install.sh`.
2. When users have had time to update, replace the `RELEASE_SIGNING_KEY` secret with the new
   key. Binaries that know only the old key refuse the new releases ("signed by key X, which
   this build does not trust"); they update in two steps (first to the last release signed
   by the old key) or reinstall with `install.sh`.
3. Remove the old key from both lists in a later kit release. If a key leaks, remove it at
   once, rotate, and release every tool.

## Releasing kit

Bump `dyn/kit/VERSION`, commit, tag `vX.Y.Z` (CI checks the tag matches), then in each tool
move the `rev` in `dyn.dcf` and the `@vX.Y.Z` in its workflows, and run `dyn get`.

## Development

`just verify` runs `dyn check`, `dyn vet`, `dyn fmt --check`, the tests (plain,
`--check-memory`, `--race`), the signing script tests and the offline signed self-update
test (they need OpenSSL 3), shellcheck and actionlint, as CI does. `mise.toml` pins Dyn
and both linters; the justfile runs them through `mise exec`.

## License

MIT; see [LICENSE](LICENSE).
