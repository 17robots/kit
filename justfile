set shell := ["bash", "-euo", "pipefail", "-c"]
dyn := env('DYN', 'mise exec -- dyn')
shellcheck := env('SHELLCHECK', 'mise exec -- shellcheck')
actionlint := env('ACTIONLINT', 'mise exec -- actionlint')

# Typecheck, vet and format-check all kit Dyn packages
check:
    for pkg in dyn/kit dyn/kit/site dyn/kit/pg dyn/kit/tls dyn/kit/webview; do \
      {{dyn}} check "$pkg"; \
      {{dyn}} check "$pkg" --target aarch64-macos; \
      {{dyn}} vet "$pkg"; \
      {{dyn}} fmt --check "$pkg"; \
    done
    {{dyn}} check dyn/kit/webview --target x86_64-windows

# Run the package tests, plain and under the memory and race checkers, then the signing
# script tests (they need openssl 3; minisign too, when installed)
test:
    for pkg in dyn/kit dyn/kit/site dyn/kit/pg dyn/kit/tls dyn/kit/webview; do \
      {{dyn}} test "$pkg"; \
      {{dyn}} test "$pkg" --check-memory; \
      {{dyn}} test "$pkg" --race; \
    done
    bash dyn/kit/scripts/release_sign_test.sh
    bash dyn/kit/scripts/install_verify_test.sh
    DYN="{{dyn}}" bash dyn/kit/scripts/self_update_signed_e2e.sh

fmt:
    for pkg in dyn/kit dyn/kit/site dyn/kit/pg dyn/kit/tls dyn/kit/webview; do {{dyn}} fmt "$pkg"; done

# Lint the shell scripts and the workflows (actionlint runs shellcheck on each run: block)
lint:
    {{shellcheck}} dyn/kit/scripts/*.sh
    {{shellcheck}} -s sh dyn/kit/self_update.sh
    {{actionlint}}

verify: check test lint
