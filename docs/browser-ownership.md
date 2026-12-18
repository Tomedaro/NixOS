# Browser ownership

## Current decision

The selected Zen Beta integration is intentionally system-owned. Its NixOS
choice module supplies both the Zen package and FirefoxPWA through the internal
`workstationInternal.browser.systemPackages` option, and wraps Zen with
FirefoxPWA as a native-messaging host. The host package aggregator appends that
typed list at the browser boundary, preserving the historical package order
without relying on cross-module list-definition order. This keeps browser
desktop metadata out of the Home Manager user profile.

Declarative browser profile adoption is a separate decision and remains
deferred. Home Manager does not currently own `~/.zen`, `~/.mozilla`,
`profiles.ini`, browser settings, bookmarks, search configuration, extensions,
or MIME defaults. Existing browser and PWA data remains mutable state.

| Boundary | Current owner | Support state |
| --- | --- | --- |
| Zen Beta package | selected browser NixOS module | supported |
| FirefoxPWA package and Zen native-messaging wrapper | selected browser NixOS module | supported |
| `BROWSER=zen-beta` | Daniil's Home Manager root | supported |
| Zen and Mozilla profiles | user-managed mutable state | deferred from declarative adoption |
| MIME/default-application policy | existing runtime/user state | deliberately unchanged |

## Why package and profile ownership are separate

Zen's upstream flake supports installing its package through either
`environment.systemPackages` or `home.packages`. Its Home Manager module is a
larger ownership boundary: enabling it installs the browser package, and a
non-empty profile declaration writes `profiles.ini` and files inside the
profile tree.

Desktop entries and MIME associations also follow XDG precedence. User data is
searched before system data, and user `mimeapps.list` files override lower
levels. Moving an otherwise identical browser or FirefoxPWA package into the
Home Manager profile can therefore change which desktop file is considered the
default handler.

An isolated migration attempt demonstrated that exact package-derivation and
executable equality were insufficient: user-profile desktop/MIME metadata
changed the effective handler for `application/vnd.mozilla.xul+xml`. That move
was rejected. Package installation remains at the system level, where current
runtime behavior is already established.

## Persistent contract

- The browser's system module (`modules/programs/browser/zen-beta/system.nix`)
  owns its packages; its profile module (`zen-beta/default.nix`) stays deferred
  and is not imported by host or user composition roots.
- Zen Beta and FirefoxPWA are declared by the Zen system module, then appended
  by the residual host package aggregator through the typed internal browser
  package option. Neither package is named in the residual list or Daniil's
  Home Manager package list.
- Zen is wrapped with the same `pkgs.firefoxpwa` native-messaging host.
- This boundary does not declare or rewrite MIME defaults and does not touch
  browser data.

## Future declarative profile adoption

Profile adoption is optional work, not unfinished package ownership. If it is
attempted later, it requires its own explicit phase:

1. close all browser and FirefoxPWA processes;
2. make recoverable backups of the relevant profiles and user XDG association
   files;
3. record the current URL, HTML, XUL, and PWA desktop handlers;
4. decide and declare the intended MIME/default policy before changing profile
   placement;
5. test the Home Manager profile module against a disposable profile copy;
6. verify native messaging, installed PWAs, profile selection, extensions,
   bookmarks, and effective default handlers; and
7. activate only through the guarded migration/rollback workflow.

Until that contract exists, importing the Zen profile module into a real user
is a regression.

## Host implications

`Singularity` imports the Zen system module directly. A future host can import
the same module to reuse the Zen package and native-messaging integration, but its browser profiles,
installed PWAs, credentials, and default-application state are not provisioned
by this repository. Those remain explicit restore or adoption work.
