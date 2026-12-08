---
name: nix-packaging
description: Override a Nix package's version or write a custom package at nixpkgs quality. Use when the user wants to update, pin, override or package software for Nix or NixOS.
---

# Nix packaging

Assume nothing about the user's configuration. Read it first to learn how nixpkgs is sourced and where packages go. If you can't find it, ask.

Shallow clone (or refresh) https://github.com/NixOS/nixpkgs into `/tmp/nixpkgs` as reference.

## New version of an existing package
Use `overrideAttrs` on the existing package; don't copy it. Read the original first. Reset every changed hash (source and dependencies) to `lib.fakeHash`, otherwise Nix may silently reuse the old files.

## New package
Compare 2-3 similar packages in `/tmp/nixpkgs` and follow the simplest one
that fits (note which ones you compared and what you borrowed).

- Binary (default when one is given): inspect its format and needed libraries without running it (no `ldd`), then patch or wrap it.
- Source (when asked, or when there is no binary): clone it into `/tmp` and work out the build from its own build files.

## Quality
Follow `/tmp/nixpkgs/pkgs/README.md` and the language's docs in `/tmp/nixpkgs/doc/`. Where they differ from this list, they win.

- Use the language's builder when one exists, with `finalAttrs:` instead of `rec`.
- Fetch releases by `tag`, other commits by full `rev`. Use SRI hashes.
- Put build tools in `nativeBuildInputs` and libraries in `buildInputs`. Prefer `strictDeps = true`.
- Use nixpkgs libraries over bundled copies where upstream supports it.
- Prefer the minimal solution: autoPatchelf + wrapper over FHS, only the
  libs autoPatchelf actually needs, narrow uaccess udev rules over broad
  `MODE="0666"` matches. Drop optional broken bits with a comment instead
  of pulling in obsolete libs.
- Custom phases call `runHook` before and after.
- Keep tests on. Skip only the failing ones, with a comment saying why.
- Comment every patch and workaround. Link upstream when possible.
- Add a version check and update script as similar packages do.
- `meta` needs an accurate `description`, `homepage`, `license`, `mainProgram` and `platforms`, plus `sourceProvenance` for binaries. Never guess the license or invent maintainers.
- Only list platforms the package can actually support.
- Format with `nixfmt`.

## Review before handing over
Reread the result next to the similar packages and fix:

- unused arguments, inputs and flags
- workarounds that are no longer needed (remove one, rebuild)
- missing runtime pieces: libraries, programs on `PATH`, desktop file, icons, shell completions, man pages

## Test new packages
For a new package (not a simple version override), a successful build is not enough. Run the app from `./result`.

- CLI: run `--version`, `--help` and one real operation.
- GUI: launch it, watch the output and confirm the window works. If there is no display or you can't see it, ask the user to try it.
- Use a temporary `HOME` so tests don't touch the user's real data.
- Fix missing libraries, programs or files, rebuild and run it again.

## Finish
Build it against the user's nixpkgs, not the `/tmp` clone. Say what you could not test. Ask before switching the system or committing.
