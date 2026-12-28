# kit

Shared code for the 17robots tools ([dam](https://github.com/17robots/dam),
[dcf](https://github.com/17robots/dcf), [deck](https://github.com/17robots/deck),
[desk](https://github.com/17robots/desk), [dial](https://github.com/17robots/dial),
[door](https://github.com/17robots/door), [draw](https://github.com/17robots/draw)):
CLI ergonomics (`term`, `diag`, `cli`, `prompt`, `context`, `doctor`, `completions`),
shared web console UI (`ui`), native HTTP/TLS/PostgreSQL clients, `<tool> schemas`,
`<tool> self-update`, release workflows, and release signing.

Current version: see [`dyn/kit/VERSION`](dyn/kit/VERSION) (`0.11.17`).

## The Dyn package: `dyn/kit`

Add it to the tool's `dyn.dcf` and run `dyn get`:

```dcf
dependencies {
  kit { git = "https://github.com/17robots/kit", rev = v0.11.17, dir = dyn/kit }
}
```

`dyn get` copies the package into `deps/kit` and pins it in `dyn.lock`. Import it by path:

```dyn
use kit "../deps/kit"

// The first desk release with a signed SHA256SUMS.txt: it and every later release must
// carry a valid signature; older ones install with a warning.
const MinSigned: str = "0.27.1"

return kit.run_self_update("17robots/desk", "desk", core.desk_version(), MinSigned, rest,
  "Restart running desk servers and agents to pick up the new binary.")
```

| File | What |
| --- | --- |
| `term.dyn` | `ColorMode`, `use_color`, `use_color_mode`, ANSI styles (`bold`, `dim`, `red`, `green`, `yellow`, `cyan`, `gray`), `format_error`/`format_warning`/`format_hint`/`format_ok`, `ansi_strip`, `display_width`, `format_table`, `format_table_styled`, `format_unified_diff` |
| `diag.dyn` | Source-located diagnostics (`Diag`, `DiagSeverity`, `render_diag`, `render_diag_json`, `render_diags_json`) with `file:line:col`, UTF-8 source snippets, `^~~~` underlines, hints, and JSON output |
| `cli.dyn` | Declarative CLI schema (`FlagDef`, `CmdDef`, `AppDef`, `ParsedFlags`), strict flag validation (`parse_flags`, `parse_flags_with_globals`, `validate_flags`) with exit code `2` + `did you mean` suggestions, help rendering (`render_app_help`, `render_cmd_help`), and `to_completion_spec` |
| `prompt.dyn` | `is_interactive_tty`, hidden-echo `read_secret`, fail-closed `confirm_action` (refuses non-TTY without `--yes`), `Progress` (`progress_start`/`progress_update`/`progress_done`), and `print_stage`/`format_stage` |
| `context.dyn` | XDG path helpers (`user_home_dir`, `xdg_config_dir`, `xdg_data_dir`, `xdg_cache_dir`), `find_upward`, multi-context `config.dcf` store (`ContextEntry`, `ContextStore`, `context_load`/`context_save`/`context_use`/`context_remove`/`context_current`), and shared Dial discovery (`DialClientConfig`, `resolve_dial_config`) |
| `doctor.dyn` | Reusable `<tool> doctor` framework (`DoctorCheck`, `DoctorStatus`, `format_doctor_report`, `run_doctor_report`) plus built-in probes (`check_binary_on_path`, `check_dcf_prefix`) |
| `completions.dyn` | `CompletionCmd`, `CompletionSpec`, `render_completions`, `run_completions_cmd` — bash/zsh/fish tab-completion generator with nested subcommands, per-command flags, and dynamic hooks |
| `ui.dyn` | Shared embedded web console design system (`console.css`, `console.js`, zero-JS mobile sidebar helpers) and `SuiteLinks` switcher (`suite_links_from_env`, `default_dev_suite_links`, `suite_links_from_env_or_dev`, `suite_links_json`, `suite_links_html`) |
| `http_client.dyn` | Pure-Dyn native HTTP/HTTPS client (`HttpClient`, `HttpResp`, `http_do`, `http_do_with_pool`, `http_client_do`, `http_client_do_no_redirect`, `http_header`) with connection pooling, cross-origin auth stripping, and TLS downgrade protection |
| `util.dyn` | Shared pure-Dyn utilities: `now_unix_secs`, `trim_ascii`, `hex_encode`/`hex_decode`, `sha256_hex`, `constant_time_equal`, `random_hex`, `env_or`, `has_flag`/`find_flag`, `levenshtein`, `did_you_mean`, `format_did_you_mean` |
| `self_update.dyn` | `run_self_update` (the whole subcommand), `self_update`, `self_update_compare`, `self_update_latest` (prefers `http_client.dyn`, falls back to `curl`), `self_update_parse_latest_location`, `self_executable`, `self_update_manager` |
| `self_update.sh` | the download, checksum and swap step, embedded with `#load` |
| `schemas.dyn` | `run_schemas_cmd`, `install_schemas`, `ensure_schemas`, `register_dcf_prefix`, `register_dcf_prefix_in_err` — shared `<tool> schemas` installer and `$<tool>` prefix registration for `dcf lsp` |
| `site/` | shared static documentation site generator (`use kitsite "../deps/kit/site"`): markdown, syntax highlighting, search index, page frame, and embedded `site.js` |
| `pg/` | shared PostgreSQL URL parser (RFC 3986 percent-decoding, IPv6), libpq `sslmode`/`PGSSLROOTCERT`/`~/.postgresql/root.crt` resolution, and Linux (lazy-`dlopen` OpenSSL via `kit/tls`) / macOS (pure-Dyn `std/net/tls13`) STARTTLS upgrade (`use kitpg "../deps/kit/pg"`) |
| `tls/` | Linux lazy-loaded OpenSSL 3/4 adapter (`use kittls "../deps/kit/tls"`) via `dlopen`/`dlsym`: client/server TLS, ALPN, `evented.Transport`, HTTP/3 QUIC, and low-level OpenSSL wrappers with zero eager `libssl`/`libcrypto` linkage |
| `webview/` | cross-platform native desktop WebView shell (`use kitwebview "../deps/kit/webview"`): `WebviewConfig`, `default_config`, `run_webview` (Linux lazy-`dlopen` GTK3/WebKitGTK4.1, macOS Cocoa/WKWebView, Windows Win32/WebView2), deterministic port pool (`deterministic_port`, `is_tcp_port_free`, `pick_available_port`), and HTTP health identity probes (`probe_http_health`, `wait_for_http_health`) |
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
      dyn_version: 0.1.0-preview.85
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
`arm64_runtime_packages`, `macos_cross`, `sbom`, `sbom_license`, `kit_dir`, `sign`,
`environment`. `RELEASE_SIGNING_KEY` is a secret of the tool's `release` environment, not an
organization secret; [Release signing](#release-signing) has the setup.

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
release field binds the signature to one tool and version: a signature for dam cannot pass
for desk, or for another dam version. The signer writes that field, though, so it limits
replaying a signature, not a stolen key: whoever holds the private key can sign anything for
any tool. Keeping the key out of reach (below) is what protects it. Legacy minisign
signatures (`Ed`, over the file itself) are refused everywhere. A key id is the first 8
bytes of SHA-256 over the raw public key, shown as minisign shows ids (`13081604649E754A`).

- `<tool> self-update` downloads `SHA256SUMS.txt` and the signature, checks it natively
  against the keys in `release_keys.txt` (compiled in), and only then takes the archive's
  checksum from it. A signature that is there must verify. A release at or after the tool's
  `min_signed` version (the argument to `run_self_update`) without one is refused; an older
  one installs with a warning, so explicit downgrades to old releases keep working.
- The tools' `install.sh` carry `scripts/install_verify.sh`: they check the signature with
  `minisign` or OpenSSL 3. With neither (a stock Mac: LibreSSL has no BLAKE2b and cannot
  verify Ed25519 through `pkeyutl -rawin`, checked against LibreSSL 4.4.1), a release from
  `min_signed` on is refused with a hint to `brew install minisign`; an older one is checked
  against SHA-256 only, with a warning.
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

**Signing.** The publish job runs in the caller repository's `release` environment (input
`environment`). It writes the `RELEASE_SIGNING_KEY` secret (an Ed25519 private key, PKCS#8
PEM) to a 0600 file, refuses a key that is not in the caller's `deps/kit/release_keys.txt`,
signs with `scripts/release_sign.sh`, verifies the result and removes the key. It never
prints the key. A tag without the secret fails; `sign: false` publishes unsigned
(emergencies only; the tools then refuse that release).

**Where the key lives.** Not in an organization or repository secret: any workflow on any
branch of a repository can read those, so anyone who can push a branch to any tool could
print the key. Each tool keeps it as a secret of its `release` environment, which admits
only `v*` tags, and a tag ruleset lets only admins create, move or delete `v*` tags. A
called workflow sees an environment secret only when its job names the environment (kit's
publish job does) and the caller passes the secret, by name as below or with
`secrets: inherit`; a secret that is not passed is empty, and signing then fails. Set it up
once per tool (needs repository admin):

```sh
key=~/.config/17robots/release-signing/release-signing-key.pem
for t in dam desk door dial draw deck; do
  r=17robots/$t
  # The release environment; only refs matching the v* tag policy may run in it.
  gh api -X PUT "repos/$r/environments/release" \
    -F 'deployment_branch_policy[protected_branches]=false' \
    -F 'deployment_branch_policy[custom_branch_policies]=true'
  gh api -X POST "repos/$r/environments/release/deployment-branch-policies" \
    -f name='v*' -f type=tag
  # The key, as a secret of that environment (read from the file, never echoed).
  gh secret set RELEASE_SIGNING_KEY --env release -R "$r" < "$key"
  # Only repository admins (built-in role 5) may create, update or delete v* tags.
  gh api -X POST "repos/$r/rulesets" --input - <<'JSON'
{
  "name": "release tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/tags/v*"], "exclude": [] } },
  "rules": [{ "type": "creation" }, { "type": "update" }, { "type": "deletion" }],
  "bypass_actors": [{ "actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always" }]
}
JSON
done
```

The caller's release workflow then passes the secret by name:

```yaml
jobs:
  release:
    uses: 17robots/kit/.github/workflows/release.yml@v0.2.0
    secrets:
      RELEASE_SIGNING_KEY: ${{ secrets.RELEASE_SIGNING_KEY }}
```

Check with `gh api repos/17robots/<tool>/environments/release` and
`gh api repos/17robots/<tool>/rulesets`. Required reviewers on the environment add a manual
approval before each signing, if wanted.

**Rotating the key.**

1. Generate a key (`openssl genpkey -algorithm ed25519 -out key.pem`; keep it 0600, offline),
   and add `bash dyn/kit/scripts/release_sign.sh public-key key.pem` as a new line of
   `release_keys.txt` and of `KIT_RELEASE_KEYS` in `scripts/install_verify.sh` (the tests
   check they match). Release kit, then every tool (still signed by the old key), and copy
   the new `install_verify.sh` block into their `install.sh`.
2. When users have had time to update, replace the `RELEASE_SIGNING_KEY` secret of every
   tool's `release` environment with the new key. Binaries that know only the old key refuse the new releases ("signed by key X, which
   this build does not trust"); they update in two steps (first to the last release signed
   by the old key) or reinstall with `install.sh`.
3. Remove the old key from both lists in a later kit release. If a key leaks, remove it at
   once, rotate, and release every tool.

## Releasing kit

Bump `dyn/kit/VERSION`, commit, tag `vX.Y.Z` (CI checks the tag matches), then in each tool
move the `rev` in `dyn.dcf` and the `@vX.Y.Z` in its workflows, and run `dyn get`.

## Development

`just verify` (or `deck run verify`) runs `dyn check`, `dyn vet`, `dyn fmt --check`, the tests (plain,
`--check-memory`, `--race`), the signing script tests and the offline signed self-update
test (they need OpenSSL 3), shellcheck and actionlint, as CI does. `mise.toml` pins Dyn
and both linters; both `justfile` and `deck.dcf` run them through `mise exec`.

## License

MIT; see [LICENSE](LICENSE).
