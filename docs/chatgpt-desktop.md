# ChatGPT Desktop

OpenAI's Linux preview app, packaged by the `llm-agents` input (repackaged
official `.deb` with its bundled Electron, pinned by SHA-256).
`modules/programs/chatgpt-desktop` installs it and binds Super+Shift+I (focus
class `chatgpt`, or launch). `users/daniil/chatgpt-desktop.nix` enables it.

## Why this packaging

- `llm-agents` (selected): already an input; official binary.
- ChatGPT Community (`ilysenko/codex-desktop-linux`): official binary plus
  optional patches and signed-metadata pin checks. Rejected for now: in a
  test it failed to sync its bundled plugin marketplace, and its nixpkgs had
  an older glibc than the system Mesa needs (EGL failed). Forcing it onto our
  nixpkgs failed its loader audit. Revisit when these are fixed upstream.
- nixos-chatgpt, ChatGPT++, ChatGPT Layer: no advantage or not Nix packages.

## State and ownership

The app owns `~/.config/Codex`, `~/.codex` and its caches; nothing here
manages them. It can read and change shared `~/.codex` configuration,
credentials and sessions, so back them up before first use of Work. OMP does
not use it: OMP has its own OpenAI OAuth provider and `~/.omp/agent`.

The package patches ELF loaders, adds Bubblewrap to PATH, patches the ASAR,
and while running patches runtimes it downloads into `~/.cache/codex-runtimes`.
Those runtimes are not pinned by Nix.

## Update and roll back

`nix flake update llm-agents`, review the lock diff, build the system, then
`rebuild`. Rolling back the generation does not roll back app data, which may
not be backward-compatible. `enable = false` removes package and binding only.

## Known limits

- Native Wayland is experimental upstream. If focus, scaling or input break,
  test XWayland: `env -u NIXOS_OZONE_WL chatgpt --ozone-platform=x11`. Never
  disable the sandbox as a workaround.
- Computer Use is unavailable in the Linux preview.
- Only an unsigned-in launch has been verified. Sign-in, Work, plugins, MCP,
  global shortcuts via the portal, file chooser and notifications are untested.
- Appearance: choose Dark and set Instrument colours (`#0d0c0a`, `#e9deca`,
  `#efb75b`) in the app; there is no declarative theme.
