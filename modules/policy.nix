# Security and exposure invariants for this workstation. Every rule is a NixOS
# assertion, so `rebuild`, `nix flake check` and CI all enforce it and a failure
# names every broken rule.
{
  config,
  lib,
  ...
}: let
  user = config.workstation.user.name;
  sorted = builtins.sort builtins.lessThan;
  rule = message: assertion: {inherit assertion message;};
  is = name: actual: expected: rule "${name} must be ${builtins.toJSON expected}, got ${builtins.toJSON actual}" (actual == expected);

  zones = config.services.firewalld.zones;
  zonePorts = zone: sorted (map (p: "${toString p.port}/${p.protocol}") zones.${zone}.ports);
  zoneRules = zone:
    [
      (is "firewalld ${zone}.forward" zones.${zone}.forward false)
      (is "firewalld ${zone}.masquerade" zones.${zone}.masquerade false)
    ]
    ++ map (field: is "firewalld ${zone}.${field}" zones.${zone}.${field} []) [
      "interfaces"
      "sources"
      "protocols"
      "sourcePorts"
      "forwardPorts"
      "rules"
    ];

  anki = config.systemd.services.anki-sync-server.serviceConfig;
  ankiEnv = anki.Environment;
  ankiHost = config.services.nginx.virtualHosts.${config.workstation.network.ankiSyncHostname};
  sysctl = config.boot.kernel.sysctl;
in {
  assertions =
    [
      # Installation state
      (is "system.stateVersion" config.system.stateVersion "26.05")
      (is "home.stateVersion" config.home-manager.users.${user}.home.stateVersion "26.05")

      # Accounts and Nix daemon access
      (is "services.openssh.enable" config.services.openssh.enable false)
      (is "initialPassword of ${user}" config.users.users.${user}.initialPassword null)
      (is "groups of ${user}" (sorted config.users.users.${user}.extraGroups) (sorted [
        "wheel"
        "input"
        "networkmanager"
        "video"
        "audio"
        "libvirtd"
        "kvm"
      ]))
      (is "virtualisation.docker.enable" config.virtualisation.docker.enable false)
      (is "nix.settings.trusted-users" config.nix.settings.trusted-users ["root"])
      (is "nix.settings.allowed-users" config.nix.settings.allowed-users [user])
      (is "nix.settings.accept-flake-config" config.nix.settings.accept-flake-config false)
      (is "programs.fuse.userAllowOther" config.programs.fuse.userAllowOther false)

      # Firewall: firewalld owns nftables; only listed services and ports are open.
      (is "networking.firewall.enable" config.networking.firewall.enable false)
      (is "networking.nftables.enable" config.networking.nftables.enable true)
      (is "networking.nftables.flushRuleset" config.networking.nftables.flushRuleset false)
      (is "networking.nftables.ruleset" config.networking.nftables.ruleset "")
      (is "networking.nftables.rulesetFile" config.networking.nftables.rulesetFile null)
      (is "networking.nftables.tables" config.networking.nftables.tables {})
      (is "virtualisation.libvirtd.firewallBackend" config.virtualisation.libvirtd.firewallBackend "iptables")
      (is "services.firewalld.enable" config.services.firewalld.enable true)
      (is "firewalld DefaultZone" config.services.firewalld.settings.DefaultZone "public")
      (is "firewalld FirewallBackend" config.services.firewalld.settings.FirewallBackend "nftables")
      (rule "workstation.network.trustedConnectionUuids must not be empty" (config.workstation.network.trustedConnectionUuids != []))
      (is "firewalld public services" (sorted zones.public.services) ["dhcpv6-client"])
      (is "firewalld home services" (sorted zones.home.services) (sorted [
        "dhcpv6-client"
        "kdeconnect"
      ]))
      (is "firewalld public ports" (zonePorts "public") [])
      (is "firewalld home ports" (zonePorts "home") (sorted [
        "21027/udp"
        "38459/tcp"
        "38459/udp"
        "80/tcp"
        "443/tcp"
      ]))
      (is "services.syncthing.openDefaultPorts" config.services.syncthing.openDefaultPorts false)
      (is "steam remotePlay.openFirewall" config.programs.steam.remotePlay.openFirewall false)
      (is "steam dedicatedServer.openFirewall" config.programs.steam.dedicatedServer.openFirewall false)
      (is "steam localNetworkGameTransfers.openFirewall" config.programs.steam.localNetworkGameTransfers.openFirewall false)

      # DNS: NetworkManager's resolvconf, no local resolver or injected servers.
      (is "services.resolved.enable" config.services.resolved.enable false)
      (is "networking.networkmanager.dns" config.networking.networkmanager.dns "default")
      (is "networking.networkmanager.insertNameservers" config.networking.networkmanager.insertNameservers [])
      (is "networking.networkmanager.appendNameservers" config.networking.networkmanager.appendNameservers [])
      (is "networking.nameservers" config.networking.nameservers [])
      (is "networking.resolvconf.enable" config.networking.resolvconf.enable true)

      # Kernel hardening
      (is "sysctl net.core.bpf_jit_enable" sysctl."net.core.bpf_jit_enable" 1)
      (is "sysctl net.core.bpf_jit_harden" sysctl."net.core.bpf_jit_harden" 2)
      (rule "sysctl net.core.bpf_jit_kallsyms must stay unset" (!(sysctl ? "net.core.bpf_jit_kallsyms")))

      # Anki sync: loopback service behind nginx, hashed credential, hardened unit.
      (rule "workstation.network.ankiSyncHostname must be set" (config.workstation.network.ankiSyncHostname != ""))
      (is "services.nginx.enable" config.services.nginx.enable true)
      (is "security.acme.acceptTerms" config.security.acme.acceptTerms true)
      (is "anki nginx enableACME" ankiHost.enableACME true)
      (is "anki nginx forceSSL" ankiHost.forceSSL true)
      (rule "anki nginx must cap request bodies at 1 GB" (lib.hasInfix "client_max_body_size 1000000000" ankiHost.extraConfig))
      (is "anki nginx proxyPass" ankiHost.locations."/".proxyPass "http://127.0.0.1:27701")
      (rule "anki sync port 27701 must not be opened" (!(builtins.elem 27701 config.networking.firewall.allowedTCPPorts)))
      (rule "anki must not receive plaintext SYNC_USER credentials" (lib.all (entry: !(lib.hasPrefix "SYNC_USER" entry)) ankiEnv))
      (is "anki LoadCredential" anki.LoadCredential ["anki-sync-password-hash:/var/lib/anki-sync-server-credentials/password.phc"])
      (is "anki CapabilityBoundingSet" (toString anki.CapabilityBoundingSet) "")
      (is "anki UMask" (toString anki.UMask) "0077")
      (is "anki TasksMax" (toString anki.TasksMax) "256")
      (is "anki MemoryHigh" (toString anki.MemoryHigh) "3G")
      (is "anki MemoryMax" (toString anki.MemoryMax) "4G")
      (is "anki MemorySwapMax" (toString anki.MemorySwapMax) "1G")
    ]
    ++ map (entry: rule "anki Environment must contain ${entry}" (builtins.elem entry ankiEnv)) [
      "PASSWORDS_HASHED=1"
      "SYNC_HOST=127.0.0.1"
      "SYNC_PORT=27701"
      "MAX_SYNC_PAYLOAD_MEGS=1000000"
    ]
    ++ map (key: is "anki ${key}" anki.${key} true) [
      "NoNewPrivileges"
      "PrivateTmp"
      "PrivateDevices"
      "ProtectClock"
      "ProtectControlGroups"
      "ProtectKernelLogs"
      "ProtectKernelModules"
      "ProtectKernelTunables"
      "LockPersonality"
      "RestrictRealtime"
      "RestrictSUIDSGID"
    ]
    ++ zoneRules "public"
    ++ zoneRules "home";
}
