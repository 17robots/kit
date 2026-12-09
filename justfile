set shell := ["bash", "-euo", "pipefail", "-c"]
dyn := env('DYN', 'mise exec -- dyn')

# Typecheck and vet the Dyn package
check:
    {{dyn}} check dyn/kit
    {{dyn}} vet dyn/kit

# Run the package tests, plain and under the memory and race checkers
test:
    {{dyn}} test dyn/kit
    {{dyn}} test dyn/kit --check-memory
    {{dyn}} test dyn/kit --race

fmt:
    {{dyn}} fmt dyn/kit

# Lint the shell scripts and the workflows
lint:
    shellcheck dyn/kit/scripts/*.sh
    shellcheck -s sh dyn/kit/self_update.sh
    actionlint

verify: check test lint
