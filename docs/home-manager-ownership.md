# Home Manager ownership

Supported configurations use explicit user-owned Home Manager composition.
Active `home-manager.sharedModules` transport has been eliminated.

## Ownership layers

- `modules/core/users.nix` owns NixOS/Home Manager integration, NixOS user
  creation, integration policy (`useGlobalPkgs`, `useUserPackages`, backup
  behavior), and the assertion that `home-manager.sharedModules` stays empty.
- `hosts/Singularity/default.nix` owns the concrete `daniil@Singularity` Home
  Manager installation compatibility baseline (`home.stateVersion = "26.05"`).
- `users/daniil/default.nix` is the reusable Home Manager entrypoint for Daniil.
  Its constructor accepts the user-facing choice catalog and selections plus
  the explicit editor, desktop, Spicetify, Thunderbird, and pinned personal
  package dependencies, then returns a `homeManager`-class module. It deliberately
  does not set
  `home.stateVersion`, username, UID, or home directory.

Pinned Home Manager's NixOS integration derives username, UID (when defined),
and home directory from the corresponding NixOS user.

## Explicit user composition

No repository module assigns `home-manager.sharedModules`. The NixOS integration
assertion and the flake's structural boundary check both reject its
reintroduction. Personal modules must be selected by a concrete user's
composition root rather than silently applied to every managed account.

Previously dormant alternatives now expose their ownership without becoming
supported: pure personal implementations are `homeManager`-class modules, while
mixed Plasma, Neovim, HyprPanel, Noctalia, Caelestia, and NVK implementations have
separate system and user sides. Their pending, legacy, or experimental catalogue
status still prevents selection. Missing upstream inputs were not restored and
no dormant feature was activated.
The extracted CLI user layer now includes Starship, tmux, lazygit, Cava,
direnv, and btop as `homeManager`-class modules imported directly by
`users/daniil/default.nix`. There is no longer an assertion limiting Home Manager
to one managed user; each account must compose its own personal features.

Supported terminal, editor, terminal file-manager, and shell choices expose a
user-side module constructor in `lib/choices.nix`. The concrete host binds the
selection values and exact external dependencies; `users/daniil/default.nix`
selects and imports the resulting Home Manager modules. This keeps the choice
catalog shared without giving reusable user modules `osConfig`, general flake
`inputs`, or Home Manager `extraSpecialArgs`.

The twelve supported user-side implementations—Kitty, Alacritty, WezTerm,
Nixvim, NvChad, VS Code, Helix, Emacs, Yazi, lf, Zsh, and Bash—are explicitly
`homeManager`-class modules. WezTerm retains its selected system font module,
and VS Code retains its selected NixOS unfree predicate, as optional system
sides of the same catalog entries. Other choices have no empty NixOS wrapper.

The user root now owns `EDITOR`, `VISUAL`, `BROWSER`, and `TERMINAL`. Values are
still derived from the typed choice catalog. The selected Zen Beta package and
its FirefoxPWA native-messaging integration remain system-owned through the
browser choice's explicit NixOS module and typed internal package channel.
Browser profile modules are not composed; mutable profile adoption is a distinct
deferred boundary. See `docs/browser-ownership.md`.

Nixvim receives only its platform package collection and selected terminal;
NvChad receives only its upstream Home Manager module; Helix receives only the
pinned nixpkgs source used in its nixd expression; Bash and Zsh receive only the
pinned `dev-shells` path used by their template aliases.

Supported desktops now expose both sides of their ownership boundary in the
choice catalog. Hyprland, GNOME, and i3 retain NixOS modules for display-manager,
window-manager, package, and service policy, while their personal configuration
is composed by `users/daniil/default.nix`. Supported Waybar and its minimal and
stylish configurations are user-only choice constructors. The selected desktop
receives only the concrete bar, theme, application, appearance, and localization
values its Home Manager constructor needs.

Gruvbox and Catppuccin were already entirely personal configuration despite
being transported through NixOS wrappers. They are now direct
`homeManager`-class modules. Hyprland wallpaper/configuration files, variables,
idle/lock behavior, Rofi, SwayNotificationCenter, Waybar, and wlogout are likewise
user-owned. GNOME dconf and i3/picom/Dunst/Polybar configuration follow the same
boundary. GNOME derives personal paths from `config.home.username`, so standalone
composition follows the selected Home Manager identity rather than a NixOS user
option.

The former `workstationSelections` import-time escape hatch is removed. Desktop,
bar, and Waybar-theme selection now occurs in explicit user composition; system
selection still uses the typed desktop catalog. Legacy, experimental, and pending
alternatives remain dormant and are not silently legitimized by their explicit
ownership split.

MangoHud is a direct `homeManager`-class module at
`modules/programs/games/mangohud.nix`. Daniil's root imports it only when its
explicit `userSelections.games` is true. Singularity passes the same gaming
choice to both system and user composition. Steam, GameMode, Gamescope,
graphics, firewall, and gaming package policy remain in the system module.
MangoHud's settings, session-wide integration, and MPV override are preserved.

GeForce NOW launches its official Flatpak directly on Wayland, with its bundled
Gamescope path disabled. The launcher temporarily sets the selected monitor
(prefer the Dell S2721DGF, otherwise focused/first) to scale 1 and places GFN
fullscreen there. Closing GFN, startup failure, or `geforce-now --reset` restores
declarative Hyprland state; the next launch also recovers interrupted sessions.
Other monitors retain their geometry and bit depth during the session.
GFN no longer depends on the host Gamescope package, security wrapper, or socket
bridge. Steam's Gamescope configuration is unchanged.

B4C validation evaluates a temporary second Home Manager user, checks that
Daniil's personal payloads do not appear there, and tests that injecting a shared
module fails the new ownership assertion. It also evaluates standalone Daniil
composition with gaming enabled and disabled under an alternate identity.
These probes add no real account. They do not claim full multi-user runtime
isolation: host-global packages, services, and Nix access policy remain shared
system decisions.

On NixOS, these extracted modules now receive Home Manager's `pkgs` argument.
Singularity currently sets `home-manager.useGlobalPkgs = true`, so this is the same
package set that the old NixOS wrappers captured. Standalone Home Manager reuse can
therefore use its own package set naturally instead of depending on NixOS module
context.

MPV and OBS Studio are also `homeManager`-class modules selected directly by
`users/daniil/default.nix`. MPV takes `config.home.homeDirectory` from Home Manager;
both modules receive its `pkgs`. Their application settings, script/plugin lists,
and enabled state are preserved. No NixOS arguments are passed into these modules.

Daniil's 43 personal Home Manager package/output entries are declared in
`users/daniil/packages.nix`, imported by the user root. This is a personal package
selection, not a generic feature module. `hosts/Singularity/host-packages.nix`
retains the residual system package list and coupled administrator/runtime tools.
The selected browser's system module owns Zen Beta and FirefoxPWA through a typed
internal list that the host package aggregator appends at the existing browser
boundary. Package installation therefore follows the browser selection without
changing package order or the system-level XDG precedence boundary.

Bzmenu and yt-x remain the exact derivations selected from their locked flake
inputs, but Singularity now passes them as explicit package constructor arguments
to Daniil's user composition. They are personal commands rather than host policy:
bzmenu remains a user-session client of the system BlueZ service, and yt-x retains
its wrapped runtime dependency closure. Neither package installs a desktop entry,
so this move does not add a Home Manager MIME-cache or default-application delta.

FreeTube, qimgv, feh, Foliate, Sioyek, guvcview, Obsidian, Ludusavi, and GitHub
Desktop are user-owned applications. Their packages are unchanged, but they are
no longer installed globally by the host. Other accounts do not inherit these
applications merely by using Singularity. The i3 module retains its independent
feh dependency for its wallpaper capability. The explicit `feh.doc` entry preserves
the documentation output previously selected by NixOS's extra-output policy.

The system-to-user migration checks Daniil's declarative command and desktop
metadata resolution using the actual NixOS system and per-user profiles. Existing
package order outside the nine moved entries is preserved. No application
service, MIME default, user permission, or runtime activation is added.

Anki's personal client is the stock pinned `pkgs.anki-bin` in Daniil's Home
Manager package list. The former host-global wrapper forced
`QTWEBENGINE_CHROMIUM_FLAGS=--no-sandbox`; it was removed after the exact stock
package rendered and exited normally under the current Wayland session with a
disposable empty Anki base. That test did not read the real collection or exercise
add-ons. The sync server package, credential handling, systemd service, Caddy
policy, ports, and mutable server state remain system-owned and unchanged.

EasyEffects session behavior, captive-browser, and the Pi-related lean-ctx tool
remain pending integration-specific review. Browser packages remain with their
selection and flake-input boundaries, while browser profiles remain mutable and
undeclared; device/administrator utilities are not presumed to be personal
applications.

Pi's `homeManager`-class source module remains available but is deliberately
excluded from the active user root.
The host no longer injects Pi's package or MCP constructor, and the system
build does not install its wrappers or generate its configuration. Existing
mutable Pi configuration and memory data are left untouched for separate work.

`lean-ctx` intentionally remains host-installed for now. Pi's copied mutable
runtime configuration still names `/run/current-system/sw/bin/lean-ctx`; moving
the package before that runtime boundary is redesigned and synchronized would
create an avoidable activation-time compatibility gap.

Discord is a reusable `homeManager`-class module selected by the user root. Its
existing package override and Vencord files are preserved. The system package
overlay still supplies the existing Discord build customizations. No new Discord
settings file is introduced.

Moving these direct package contributions changes their list positions. Package
identities, multiplicities, priorities, and the relative order of other packages
are preserved. The migration checks the package link trees in both orders, using
the same candidate packages. This avoids encoding historical import positions as
numeric ordering rules. Home Manager's MIME/font cache commands remain unchanged;
the link-tree comparison excludes those generated caches.

Spicetify is selected by the user root as a reusable `homeManager`-class module.
Singularity binds two explicit constructor arguments: the upstream Home Manager
module and its platform-indexed package collection. The feature selects the
platform using Home Manager's `pkgs`; neither reusable module receives the general
flake `inputs` set, `osConfig`, or extra Home Manager special arguments.

The configured Spotify package, theme, extensions, custom apps, Wayland setting,
and disabled window-manager patch are preserved. The old NixOS wrapper's Spotify
unfree predicate is removed: the existing central `allowUnfree = true` policy
already permits it. A standalone caller must supply a package set whose unfree
policy permits Spotify; a reusable user feature does not set system policy.

Thunderbird is a `homeManager`-class module selected by the user root. It receives
only the Catppuccin Thunderbird theme source lexically, not the complete flake
input set. The pinned Home Manager module embeds enterprise policies in its final
Thunderbird package. The previous NixOS policy is preserved explicitly: application
updates remain disabled, the Catppuccin extension remains installed, and the
do-not-track preference remains locked. Thunderbird is no longer installed in the
host-global profile, so other accounts do not inherit Daniil's mail client and
theme. No profiles, accounts, credentials, or mutable mail state are declared.
Home Manager also creates its canonical shared Mozilla native-messaging-host
directory using recursive per-file links. Before integration, the migration
builds that directory's actual source and checks candidate filenames for content
collisions. Unrelated existing manifests, such as FirefoxPWA's, are preserved;
same-name files must have identical content, and adopting a regular file must
not overwrite an existing backup. Symlinked parent directories,
conflicting files, and concurrent changes cause integration to be refused.

YouTube Music has no active import; this migration does not activate or rewrite
it.

Direnv is fully user-owned: its warning threshold is written through
`programs.direnv.config.global.warn_timeout` rather than the deprecated
`DIRENV_WARN_TIMEOUT` system environment variable, and Home Manager is the sole
owner of Bash/Zsh direnv hook generation.

Btop uses Home Manager's default `pkgs.btop` package, with the existing settings
and Catppuccin theme. The old unconditional CUDA/ROCm override is removed for
Singularity's Intel configuration. The pinned package already builds Intel GPU
collection; CUDA and ROCm package options add vendor-specific library lookup
support. Compiled support does not guarantee access to GPU counters, and this
change grants no additional privileges.

Hyprland no longer installs a second, system-wide btop package. Daniil's Home
Manager profile owns the executable, including its existing Hyprland key binding.
A future AMD/NVIDIA installation should explicitly review its btop runtime library
requirements; evaluation of the video-driver variants is not a telemetry test.

Do not use `osConfig` or `home-manager.extraSpecialArgs` as a universal escape
hatch. A user module should depend on NixOS state only when the user behavior is
genuinely a function of system configuration.
