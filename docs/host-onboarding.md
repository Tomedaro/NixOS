# Host onboarding

## Current status

The repository currently has one real NixOS host: `Singularity`.

The previous root-level `install.sh` and `live-install.sh` scripts were retired
because their host-creation model copied an existing host directory and then
mutated it. That is unsafe for a future multi-host setup: a copied host can
inherit filesystem UUIDs, generated hardware facts, state-version history,
network identifiers, or machine-specific tuning.

## Current Singularity rebuild

From the repository:

```bash
bash scripts/singularity-rebuild.sh --boot
```

This stages the system for **next boot**, never live-switches the desktop.
The installed `rebuild` helper is equivalent only after booting a generation
containing current repository scripts. Unverified changes should be tested
using `bash scripts/singularity-rebuild.sh`, not an older installed helper.

## Adding different hardware

Do **not** start by copying `hosts/Singularity`.

Until the provisioning phase supplies a dedicated scaffolder, treat a new host
as an explicit architecture task:

1. choose a canonical configuration/hostname identity;
2. create a fresh host directory rather than cloning another machine;
3. generate hardware data on the target machine (`nixos-generate-config`, or a
   future Facter-based workflow);
4. declare that installation's own storage, network, state-version and machine
   quirks;
5. compose only the reusable capabilities required by that machine;
6. add one explicit `nixosConfigurations.<HostName>`;
7. run repository checks and the host evaluation before deployment.

Configuration, provisioning, deployment, and external secret/mutable state are
separate concerns. A successful Nix evaluation does not imply that credentials,
NetworkManager profiles, SSH host identity, or service data have been restored.

## Browser portability

The supported Zen choice provisions the system package and FirefoxPWA native
messaging integration. It does not provision mutable Zen/Mozilla profiles,
installed PWAs, credentials, or user MIME/default-application state. A new host
must restore or deliberately adopt that state as a separate, backed-up operation;
copying `hosts/Singularity` is not a browser-data migration. See
`docs/browser-ownership.md`.

## Future provisioning

A later phase will evaluate a safe fresh-machine workflow built around normal
NixOS host modules, with `nixos-anywhere`, hardware discovery (potentially
Facter), and Disko considered separately. Disko will be tested in a VM or other
sacrificial environment before any live Singularity disk migration.
