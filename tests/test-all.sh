#!/usr/bin/env bash
set -ueo pipefail

export PATH=$PATH:/home/linuxbrew/.linuxbrew/bin

# Install dependencies
brew tap hashicorp/tap
brew install --verbose --debug hashicorp/tap/terraform

formulae=(
    summon
    summon-conjur
    summon-aws-secrets
    terraform-provider-conjur
    secretless-broker
    conjur-cli
    idsec
)

# Current Homebrew refuses to install a formula from a bare file path
# ("No available formula with the name ..."), so install the formulae from
# a throwaway local tap instead. github-update.rb goes next to them because
# the formulae require it relatively.
tap=local/hbtest
brew tap-new --no-git "${tap}"
tap_dir="$(brew --repository "${tap}")/Formula"
for formula in ${formulae[@]}; do
    cp "${formula}.rb" "${tap_dir}/"
done
cp github-update.rb "${tap_dir}/"
brew trust "${tap}" || true

for formula in ${formulae[@]}; do
    brew install --debug --build-from-source "${tap}/${formula}"
    # Installing the formula works without inteverention,
    # but testing fails without copying github-update.rb because during
    # testing the formula is run from an isloated location, not from
    # within the repo.
    # To allow testing to work, we copy in github-update.rb.
done

for formula in ${formulae[@]}; do
    cp github-update.rb /home/linuxbrew/.linuxbrew/opt/${formula}/.brew/
    brew test --debug "${tap}/${formula}"
done
