{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  flakeAliases = {
    nixpkgs-unstable.to = {
      type = "github";
      owner = "NixOS";
      repo = "nixpkgs";
      ref = "nixpkgs-unstable";
    };
    nixpkgs-head.to = {
      type = "github";
      owner = "NixOS";
      repo = "nixpkgs";
      ref = "HEAD";
    };
    nixos-unstable-small.to = {
      type = "github";
      owner = "NixOS";
      repo = "nixpkgs";
      ref = "nixos-unstable-small";
    };
    p.flake = inputs.nixpkgs;
    templates.to = {
      type = "github";
      owner = "NixOS";
      repo = "templates";
      ref = "HEAD";
    };
    nixpkgs-unfree.to = {
      type = "github";
      owner = "numtide";
      repo = "nixpkgs-unfree";
      ref = "nixpkgs-unstable";
    };
  };
in
{
  system.stateVersion = lib.mkDefault "25.05";

  environment.binsh = lib.getExe pkgs.dash;

  documentation.nixos.enable = false;

  security.sudo = {
    execWheelOnly = lib.mkDefault true;
    extraConfig = ''
      Defaults lecture = never
    '';
  };

  nix.registry = lib.mkMerge [
    flakeAliases
    (lib.mapAttrs (_: input: { flake = input; }) flakeInputs)
  ];

  nix.nixPath = lib.mkMerge [
    (lib.mapAttrsToList (name: _: "${name}=flake:${name}") (flakeInputs // flakeAliases))
  ];

  nix.channel.enable = lib.mkDefault false;
  # Disabling channels makes nix.nixPath not work
  nix.settings.nix-path = lib.mkIf (!config.nix.channel.enable) config.nix.nixPath;

  environment.sessionVariables.NIX_PATH = lib.mkIf (!config.nix.channel.enable) (lib.mkForce "");

  systemd = lib.mkMerge [
    # Cleanup channel + $HOME files
    (
      let
        deleteFile = f: "R ${f} - - - - -";
        channelsFiles = lib.flatten (
          map
            (p: [
              "%h/.nix-${p}"
              "%h/.local/state/nix/${p}"
            ])
            [
              "channels"
              "defexpr"
            ]
        );
        commonFiles =
          lib.optionals (!config.nix.channel.enable) channelsFiles
          ++ lib.optionals (config.nix.settings.use-xdg-base-directories or false) [ "%h/.nix-profile" ];
        rules = map deleteFile commonFiles;
      in
      {
        tmpfiles.rules = lib.mkMerge [
          rules
          (lib.mkIf (!config.nix.channel.enable) [
            (deleteFile "/nix/var/nix/profiles/per-user/root/channels")
          ])
        ];
        user.tmpfiles.rules = rules;
      }
    )
    (lib.mkIf config.networking.networkmanager.enable {
      network.wait-online.enable = lib.mkDefault false;
      services.NetworkManager-wait-online.enable = lib.mkDefault config.systemd.network.wait-online.enable;
    })
  ];

  networking = {
    timeServers = [ "pool.ntp.org" ];
    enableIPv6 = lib.mkDefault true;
    tempAddresses = lib.mkDefault "default"; # enable IPv6 privacy extensions
    usePredictableInterfaceNames = lib.mkDefault true;
  };

  services.ntpd-rs = {
    enable = true;
    useNetworkingTimeServers = true;
    settings = {
      source = [
        {
          address = "time.cloudflare.com";
          mode = "nts";
        }
        {
          address = "ntppool1.time.nl";
          mode = "nts";
        }
      ];
    };
  };

  environment.sessionVariables.NIXPKGS_ALLOW_UNFREE = lib.mkIf pkgs.config.allowUnfree "1";

  environment.systemPackages = with pkgs; [
    coreutils
    fd
    findutils.locate
    fzf
    git
    openssl
    ripgrep
    unzip
  ];

  programs.neovim = lib.mkDefault {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  services.tailscale = lib.mkDefault {
    enable = true;
    disableUpstreamLogging = true;
    extraSetFlags = [ "--operator=${config.users.users.joaquin.name}" ];
  };
}
