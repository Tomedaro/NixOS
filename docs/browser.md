# Browser (Zen)

Zen Beta and FirefoxPWA are installed system-wide by
`modules/programs/browser/zen-beta/system.nix`; Zen is wrapped with FirefoxPWA
as its native-messaging host. `BROWSER=zen-beta` is set by Daniil's Home Manager
root. Browser profiles are mutable state, not managed by Nix.

## Why the package is not in Home Manager

Installing the same Zen or FirefoxPWA package through Home Manager puts its
desktop files in the user profile, which XDG searches before the system one.
A tested move did exactly that and changed the default handler for
`application/vnd.mozilla.xul+xml`, so it was rejected. Keep the packages in the
system module and out of `users/daniil/packages.nix`.

## Profiles are not declarative

`zen-beta/default.nix` (the Home Manager profile module) exists but is not
imported anywhere. Importing it into a real user writes `profiles.ini` and
files inside the profile, and is a regression until a planned migration:

1. Close Zen and all FirefoxPWA apps.
2. Back up the profiles and `~/.config/mimeapps.list`.
3. Record the current handlers for URLs, HTML, XUL and the PWAs.
4. Declare the intended MIME defaults first.
5. Test the module against a copy of the profile.
6. Check native messaging, PWAs, extensions, bookmarks and default handlers.
7. Activate with a rollback plan.

A new host gets the Zen package by importing the same system module; its
profiles, PWAs and credentials must be restored separately.
