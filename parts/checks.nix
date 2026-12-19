# Cheap source checks plus evaluation-only variants. Security and exposure
# policy lives in modules/policy.nix as NixOS assertions, so evaluating any
# host below already enforces it. Formatting and linting (Nix, shell, Lua, QML,
# Python) run in treefmt (parts/dev.nix).
{
  lib,
  self,
  ...
}: {
  perSystem = {pkgs, ...}: let
    singularity = self.nixosConfigurations.Singularity;

    # Evaluate a variant's full system without building it. Discarding the
    # string context keeps the check from depending on the system closure.
    evalVariant = name: module:
      pkgs.writeText "variant-${name}" (builtins.unsafeDiscardStringContext
        (singularity.extendModules {modules = [module];}).config.system.build.toplevel.drvPath);

    templateDirectories = lib.attrNames (lib.filterAttrs
      (name: type: type == "directory" && builtins.pathExists (../dev-shells + "/${name}/flake.nix"))
      (builtins.readDir ../dev-shells));
    registeredTemplates =
      lib.unique (map (template: baseNameOf (toString template.path)) (lib.attrValues self.templates));

    sourceCheck = name: nativeBuildInputs: script:
      pkgs.runCommand name {
        inherit nativeBuildInputs;
        src = self;
      } ''
        cd "$src"
        ${script}
        touch "$out"
      '';
  in {
    checks = {
      variant-bar-waybar = evalVariant "bar-waybar" {workstation.desktop.bar = lib.mkForce "waybar";};
      variant-gaming-disabled = evalVariant "gaming-disabled" {workstation.features.gaming = lib.mkForce false;};

      template-registry = assert lib.assertMsg (lib.naturalSort templateDirectories == lib.naturalSort registeredTemplates)
      "dev-shells/default.nix must register exactly the template directories";
        pkgs.emptyFile;

      # Agents navigate the docs by links: every relative link and anchor must
      # resolve, and every topic doc must be listed in AGENTS.md "Read when".
      docs = sourceCheck "docs-check" [pkgs.lychee] ''
        # lychee builds its HTTP client even with --offline.
        export HOME="$TMPDIR" SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
        lychee --offline --include-fragments --no-progress README.md AGENTS.md docs
        for doc in docs/*.md; do
          [ "$doc" = docs/README.md ] && continue
          grep -qF "]($doc)" AGENTS.md || {
            echo "$doc is missing from the AGENTS.md \"Read when\" table" >&2
            exit 1
          }
        done
      '';

      # CI must stay pinned, unprivileged and secret-free.
      github-actions = sourceCheck "github-actions-check" [pkgs.actionlint pkgs.ripgrep pkgs.shellcheck] ''
        workflow=.github/workflows/nixos-validation.yml
        actionlint "$workflow"

        uses_count="$(rg '^[[:space:]]+uses:' "$workflow" | wc -l)"
        pinned_count="$(rg '^[[:space:]]+uses:[[:space:]]+[^[:space:]@]+@[0-9a-f]{40}([[:space:]]|$)' "$workflow" | wc -l)"
        if [ "$uses_count" -ne 2 ] || [ "$pinned_count" -ne "$uses_count" ]; then
          echo "every external GitHub Action must use a reviewed full-length commit SHA" >&2
          exit 1
        fi

        if rg -n \
          -e 'pull_request_target' \
          -e 'runs-on:[[:space:]]*self-hosted' \
          -e 'permissions:[[:space:]]*write-all' \
          -e 'secrets\.' \
          "$workflow"; then
          echo "the validation workflow must remain unprivileged and secret-free" >&2
          exit 1
        fi

        rg -q '^[[:space:]]+contents:[[:space:]]+read$' "$workflow"
        rg -q '^[[:space:]]+persist-credentials:[[:space:]]+false$' "$workflow"
        rg -q '^[[:space:]]+enable_kvm:[[:space:]]+false$' "$workflow"
      '';

      # Installation-specific state belongs under hosts/<name>/, never in
      # reusable modules or user roots.
      installation-boundary = sourceCheck "installation-boundary-check" [pkgs.ripgrep] ''
        reject() {
          local message="$1" rc
          shift
          rg -n "$@" && rc=0 || rc=$?
          case "$rc" in
            0) echo "$message" >&2; exit 1 ;;
            1) ;;
            *) echo "installation-boundary scan failed: $message" >&2; exit "$rc" ;;
          esac
        }

        reject "installation identifiers, stateVersion and foreign boot entries belong under hosts/<name>/" \
          -e '/dev/disk/by-(uuid|partuuid|label|partlabel)/' \
          -e 'fileSystems\."/mnt/' \
          -e 'root=(UUID|PARTUUID|LABEL|PARTLABEL)=' \
          -e '\bsystem\.stateVersion[[:space:]]*=' \
          -e '\bboot\.loader\.grub\.extraEntries[[:space:]]*=' \
          -e 'device[[:space:]]*=[[:space:]]*"/swapfile"' \
          modules --glob '*.nix'

        reject "generated hardware-configuration.nix must not own deliberate /mnt/* mounts" \
          -e 'fileSystems\."/mnt/' \
          hosts --glob 'hardware-configuration.nix'

        reject "home.stateVersion belongs to the concrete user@host integration" \
          -e '\bhome\.stateVersion[[:space:]]*=' \
          -U -e 'home[[:space:]]*=[[:space:]]*\{[^}]*stateVersion[[:space:]]*=' \
          modules users --glob '*.nix'
      '';
    };
  };
}
