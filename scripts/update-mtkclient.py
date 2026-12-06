#!/usr/bin/env python3
"""Update the mtkclient pin to the latest commit on upstream main."""

import json
import os
import pathlib
import re
import subprocess
import tomllib
import urllib.request

REPO = "bkerler/mtkclient"
ROOT = pathlib.Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "pkgs/mtkclient/default.nix"


def run(*args: str) -> str:
    return subprocess.check_output(args, text=True).strip()


ref = run("git", "ls-remote", "--exit-code", f"https://github.com/{REPO}.git", "refs/heads/main")
rev, _ = ref.split()

request = urllib.request.Request(f"https://api.github.com/repos/{REPO}/commits/{rev}")
if token := os.environ.get("GITHUB_TOKEN"):
    request.add_header("Authorization", f"Bearer {token}")
with urllib.request.urlopen(request, timeout=30) as response:
    date = json.load(response)["commit"]["committer"]["date"][:10]

prefetch = json.loads(run("nix", "flake", "prefetch", "--json", f"github:{REPO}/{rev}"))
source = pathlib.Path(prefetch["storePath"])
upstream_version = tomllib.loads((source / "pyproject.toml").read_text())["project"]["version"]
if not re.fullmatch(r"[a-zA-Z0-9._+-]+", upstream_version):
    raise SystemExit(f"Unexpected MTKClient version: {upstream_version!r}")

text = PACKAGE.read_text()
updated = text
for attribute, value in {
    "version": f"{upstream_version}-unstable-{date}",
    "rev": rev,
    "hash": prefetch["hash"],
}.items():
    updated, count = re.subn(
        rf'^( +{attribute} = )"[^"]+";$',
        lambda match: f'{match[1]}"{value}";',
        updated,
        flags=re.MULTILINE,
    )
    if count != 1:
        raise SystemExit(f"Expected exactly one {attribute} assignment in {PACKAGE}")

if updated == text:
    print("mtkclient is already up to date")
else:
    PACKAGE.write_text(updated)
    print(f"mtkclient updated to {rev} ({date})")
