#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

nix run --inputs-from . nixpkgs#python3 -- scripts/update-mtkclient.py
nix run --inputs-from . nixpkgs#python3 -- scripts/update-eac.py

nix run --inputs-from . nixpkgs#nix-update -- \
  --flake iloader --version stable --subpackage nodeModules --build

nix fmt
