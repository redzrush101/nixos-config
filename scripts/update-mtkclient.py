#!/usr/bin/env python3
"""Update the mtkclient pin to the latest commit on upstream main."""

import json
import os
import pathlib
import re
import subprocess
import urllib.request

REPO = "bkerler/mtkclient"
ROOT = pathlib.Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "pkgs/mtkclient/default.nix"


def run(*args: str) -> str:
    return subprocess.check_output(args, text=True).strip()


rev = run("git", "ls-remote", f"https://github.com/{REPO}.git", "refs/heads/main").split()[0]

request = urllib.request.Request(f"https://api.github.com/repos/{REPO}/commits/{rev}")
if token := os.environ.get("GITHUB_TOKEN"):
    request.add_header("Authorization", f"Bearer {token}")
with urllib.request.urlopen(request) as response:
    date = json.load(response)["commit"]["committer"]["date"][:10]

prefetch = json.loads(run("nix", "flake", "prefetch", "--json", f"github:{REPO}/{rev}"))
source = pathlib.Path(prefetch["storePath"])
upstream_version = re.search(
    r'^version = "([^"]+)"', (source / "pyproject.toml").read_text(), re.MULTILINE
).group(1)

text = PACKAGE.read_text()
updated = re.sub(
    r'version = "[^"]+";',
    f'version = "{upstream_version}-unstable-{date}";',
    text,
    count=1,
)
updated = re.sub(r'rev = "[0-9a-f]{40}";', f'rev = "{rev}";', updated, count=1)
updated = re.sub(
    r'hash = "sha256-[^"]+";', f'hash = "{prefetch["hash"]}";', updated, count=1
)

if updated == text:
    print("mtkclient is already up to date")
else:
    PACKAGE.write_text(updated)
    print(f"mtkclient updated to {rev} ({date})")
