set shell := ["bash", "-euo", "pipefail", "-c"]
dyn := env('DYN', 'mise exec -- dyn')
shellcheck := env('SHELLCHECK', 'mise exec -- shellcheck')
actionlint := env('ACTIONLINT', 'mise exec -- actionlint')

# Typecheck, vet and format-check the Dyn package
check:
    {{dyn}} check dyn/kit
    {{dyn}} vet dyn/kit
    {{dyn}} fmt --check dyn/kit

# Run the package tests, plain and under the memory and race checkers, then the signing
# script tests (they need openssl 3; minisign too, when installed)
test:
    {{dyn}} test dyn/kit
    {{dyn}} test dyn/kit --check-memory
    {{dyn}} test dyn/kit --race
    bash dyn/kit/scripts/release_sign_test.sh
    bash dyn/kit/scripts/install_verify_test.sh
    DYN="{{dyn}}" bash dyn/kit/scripts/self_update_signed_e2e.sh

fmt:
    {{dyn}} fmt dyn/kit

# Lint the shell scripts and the workflows (actionlint runs shellcheck on each run: block)
lint:
    {{shellcheck}} dyn/kit/scripts/*.sh
    {{shellcheck}} -s sh dyn/kit/self_update.sh
    {{actionlint}}

verify: check test lint
