# ChatGPT Desktop

## Decision and trust

Use the existing `llm-agents` input, revision `5330ee115c06d2b43f49e902130125eab579b22f`, ChatGPT `26.1117.41037`. It repackages [OpenAI's Linux preview](https://learn.chatgpt.com/docs/linux/linux-app) `.deb` and bundled Electron, rather than a web wrapper or macOS conversion. The x86-64 `.deb` is pinned by SHA-256 (`sha256-gw4lG2ykrUX+aQQSenkOjwD3wm7UyAOUc/cyPHxOJpI=`); this is fixed-output hash verification, not independent verification of OpenAI's signed repository metadata during the build. Review the pin when updating.

[ChatGPT Community](https://github.com/ilysenko/codex-desktop-linux) also packages the official Linux binary, provides independently selectable patches, and verifies update pins against signed metadata; its Nix build verifies the pinned hash rather than fetching signed metadata. Its Wayland shortcuts, sidebar, UI, read-aloud, editor links, usage tray and model presets might be useful, but no local comparison demonstrates enough benefit to justify another input and app patch surface yet. In particular, presets alter model selection; prefer the native picker until tested. No Community features are enabled. Community and official builds share the upstream Codex profile by default: fully quit one before running the other. Use an isolated profile for experiments and do not silently migrate data.

[nixos-chatgpt](https://github.com/csoftware-arigpt/nixos-chatgpt) is another official-binary repackager, with no demonstrated advantage over the existing input. [nix-codex](https://git.thomasave.be/thomasave/nix-codex) concerns Codex, not this Linux desktop app. [ChatGPT++](https://github.com/Shunlly/chatgpt-plusplus) and [ChatGPT Layer](https://github.com/LightHaru/chatgpt-layer) are patch/tweak systems, not native Nix packages; neither is installed. No external cache or signing key is added.

## Ownership and operation

`hosts/Singularity/default.nix` supplies the pinned package; `users/daniil/chatgpt-desktop.nix` enables it; `modules/programs/chatgpt-desktop` owns installation and the optional Hyprland binding. Super+Shift+I focuses class `chatgpt`, otherwise launches the single-instance app. Disable the binding with `hyprland.enable = false`, the app with `enable = false`, or supply a different compatible `package`. The packaged desktop entry handles `codex://`; it also advertises HTTP, HTTPS and document MIME types, but this configuration does not set it as their default handler. Project deep links have not been verified; use the browser for existing ChatGPT projects when needed.

The app owns `~/.config/Codex`, `~/.codex`, and its caches; none is made read-only, imported, deleted, or declaratively overwritten. OMP uses its own native OpenAI Codex OAuth provider and `~/.omp/agent`; it does not require a `codex` executable. Desktop startup in a clean profile used the bundled `resources/codex` (0.171.0-alpha.13), not an external CLI. The desktop app can read or change shared `~/.codex` configuration, credentials, instructions, plugins, and sessions; actual changes on the existing profile have not been audited. Back up relevant state before first sign-in or Work use. Do not override the CLI without a demonstrated reason.

The package patches bundled ELF loaders and library paths, adds Bubblewrap locally to PATH, and patches the ASAR for Nix compatibility. It also watches `~/.cache/codex-runtimes` while the app runs and patches downloaded runtime ELF files in place. This is shared mutable runtime state, not a Nix-pinned runtime. The package's executor-plugin writable-copy fix for [#10105](https://github.com/numtide/llm-agents.nix/issues/10105) is present at this pin; fresh and existing read-only cache recovery were not tested. The current executor patch chmods after copying, so an already read-only destination may still prevent the initial copy. Back up the affected cache before any manual repair. Existing Claude nix-ld configuration is unchanged; this integration does not enable it or add global libraries.

## Appearance

Open Settings → Appearance and choose Dark; use Instrument's `#0d0c0a` background, `#e9deca` foreground and `#efb75b` accent, Noto Sans UI and JetBrainsMono Nerd Font code where the controls permit. OpenAI documents native custom themes and sharing, but persistence/import format and whether all fields apply to chat are not verified here. Settings remain app-owned; no speculative JSON edits or CSS injection. Font fallback and final rendering need visual verification, especially CJK and math.

## Updates and rollback

`nix flake update llm-agents`, review the lock and package changes, then `nix build .#nixosConfigurations.Singularity.config.system.build.toplevel` before the normal switch. Nix controls the app version; the app separately downloads its runtime. Do not assume in-app updates replace a Nix store package. To roll back, select the previous NixOS generation or use `nixos-rebuild switch --rollback`; mutable app and Codex data are not rolled back and may not be backward-compatible. Disabling the module removes its package and binding, not app state.

## Validation and limitations

A clean temporary HOME launched the pinned package unsigned-in on native Wayland. Hyprland reported class `chatgpt`, `xwayland = false`; the bundled Codex app-server initialized. A renderer had `NoNewPrivs: 1` and `Seccomp: 2`; this is not proof of every sandbox layer. The app logged that native Wayland is incompatible with Vulkan and reported the desktop portal Secret interface unavailable. OpenAI calls native Wayland experimental; if focus, scaling, popouts or input fail, fully quit and test XWayland (`env -u NIXOS_OZONE_WL chatgpt --ozone-platform=x11`). Do not disable the sandbox as a workaround. The package closure measured 2,717,184,016 bytes including shared dependencies; a fresh temporary profile downloaded a large primary runtime. MangoHud appeared in GPU startup logs; its impact was not measured.

OpenAI documents desktop Computer Use as unavailable in the Linux preview. Community's optional implementation has accessibility, screenshot and input authority and is not installed or enabled. No computer control, remote control service, extra dictation service, autostart or persistent desktop helper is configured here. The upstream package does run a runtime-patching watcher during the app's lifetime. Portal GlobalShortcuts, audio, file chooser, clipboard, notifications, GPU acceleration, PSS/CPU and tray lifecycle remain unverified.

A complete Singularity system build succeeded from a filtered working-tree
snapshot, including the unrelated local edits present at the time. It was not
activated. Nix's existing low-space auto-GC ran during validation and removed
unrooted store paths; no NixOS generation was deliberately deleted.

**Manual acceptance after activation:** sign in with the existing ChatGPT account and check subscription recognition; verify Chat/history, Projects, model and reasoning selection, search/research, uploads/downloads, artifacts, microphone and notifications; test Work locally and in cloud, Codex sandbox, plugins/skills, MCP, tasks and browser integration only where the account offers them. Inspect executor errors and copied plugin permissions across restart. Check Super+Shift+I, close/reopen, clipboard/Unicode, scaling and XWayland fallback. Compare OMP operation without changing its configuration. Do not infer feature parity with chatgpt.com or API entitlement from sign-in; the browser remains the fallback.
