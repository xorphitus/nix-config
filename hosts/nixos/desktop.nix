# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, lib, pkgs, inputs, username, ... }:

let
  pkgsUnstable = import inputs.nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = {
      allowUnfree = true;
      allowBroken = true;
      cudaSupport = true;
    };
  };
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./desktop_hardware.nix
      ../../modules/shared/codex.nix
    ];

  # Bootloader.
  boot.loader = {
    efi.canTouchEfiVariables = true;

    systemd-boot = {
      enable = true;

      configurationLimit = 30;

      windows = {
        "windows" =
          let
            # To determine the name of the windows boot drive, boot into edk2 first, then run
            # `map -c` to get drive aliases, and try out running `FS1:`, then `ls EFI` to check
            # which alias corresponds to which EFI partition.
            boot-drive = "FS1";
          in
            {
              title = "Windows";
              efiDeviceHandle = boot-drive;
              sortKey = "y_windows";
            };
      };

      edk2-uefi-shell.enable = true;
      edk2-uefi-shell.sortKey = "z_edk2";
    };
  };

  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    settings.auto-optimise-store = true;
  };

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Wake on LAN
  networking = {
    interfaces = {
      enp7s0 = {
        wakeOnLan.enable = true;
      };
    };
    firewall = {
      allowedUDPPorts = [ 9 ];
    };
  };

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "C.UTF-8";
    LC_IDENTIFICATION = "C.UTF-8";
    LC_MEASUREMENT = "C.UTF-8";
    LC_MONETARY = "C.UTF-8";
    LC_NAME = "C.UTF-8";
    LC_NUMERIC = "C.UTF-8";
    LC_PAPER = "C.UTF-8";
    LC_TELEPHONE = "C.UTF-8";
    LC_TIME = "C.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Fish installation
  programs.fish.enable = true;

  # Storage group for /srv disks
  users.groups.storage = {};

  # Periodic btrfs scrub for the /srv/data RAID1 array.
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/srv/data" ];
  };

  # Weekly off-machine backup of /srv/data via restic.
  # Secrets are provisioned out-of-band under /etc/nixos/secrets/ to keep them
  # out of the nix store.
  services.restic.backups.srv-data = {
    paths = [ "/srv/data" ];
    environmentFile = "/etc/nixos/secrets/restic-environment";
    initialize = true;
    timerConfig = {
      OnCalendar = "Mon *-*-* 10:00";
      Persistent = true;
    };
    pruneOpts = [
      "--keep-weekly 8"
      "--keep-monthly 12"
      "--keep-yearly 3"
    ];
  };

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.${username} = {
    isNormalUser = true;
    description = "${username}'s desktop PC";
    extraGroups = [ "networkmanager" "wheel" "storage" ];
    packages = with pkgs; [];
    shell = pkgs.fish;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Overlays from flake inputs
  nixpkgs.overlays = [ inputs.herdr.overlays.default ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    coreutils-full
    file
    dig
    lsof
    gcc
    git
    unzip
    usbutils
    # CLI
    bat
    bottom
    delta
    dust
    hexyl
    hyperfine
    lnav
    fd
    fzf
    jq
    lsd
    nvtopPackages.nvidia
    pass
    procs
    ripgrep
    starship
    socat # required for Claude Code sandbox
    tmux # required for fzf-tmux
    yazi
    zoxide
    # Sound
    alsa-utils
    libcanberra-gtk3 # For playing *.oga files
    playerctl
    pavucontrol # GUI
    sound-theme-freedesktop
    # Development
    bubblewrap
    jujutsu
    jjui
    gemini-cli
    gh
    ghq
    gnumake
    herdr
    mise
    mermaid-cli
    podman-compose
    shellcheck
    uv
    inputs.hunk.packages.${pkgs.stdenv.hostPlatform.system}.hunk
    (pkgs.callPackage ../../modules/nixos/devtoys-cli.nix {})
    # Nix development
    deadnix
    nixd
    statix
    # GUI
    hypridle
    hyprlock
    waybar
    code-cursor
    firefox
    keepassxc
    meld
    # 26.05's musescore 4.7.0 is broken with Qt 6.11 ("New score" crash);
    # unstable has the fixed 4.7.4. Revert once 26.05 ships >= 4.7.4.
    pkgsUnstable.musescore
    pcmanfm
    remmina
    rnote
    rofi
    signal-desktop
    swaynotificationcenter
    tlaplusToolbox
    (vivaldi.override {
      proprietaryCodecs = true;
      enableWidevine = true;
      # nixos-26.05's codecs build (123075 as of Vivaldi 8.2) lacks the ffmpeg
      # ABI Vivaldi needs and crashes with "undefined symbol:
      # av_dynamic_hdr_smpte2094_app5_to_t35". Pin a newer chromium-ffmpeg
      # snap (amd64 revision) until the channel's build stops crashing.
      vivaldi-ffmpeg-codecs = vivaldi-ffmpeg-codecs.overrideAttrs (finalAttrs: _prev: {
        version = "127365";
        src = fetchurl {
          url = "https://api.snapcraft.io/api/v1/snaps/download/XXzVIXswXKHqlUATPqGCj2w2l7BxosS8_120.snap";
          hash = "sha256-9UED3F3emp71xP7KZ6Uxdpu1xjkHNXapjRsykn3T50I=";
        };
        installPhase = ''
          install -vD chromium-ffmpeg-${finalAttrs.version}/chromium-ffmpeg/libffmpeg.so $out/lib/libffmpeg.so
        '';
      });
      # GPU memory-buffer video frames render DRM video (Netflix) black on
      # NVIDIA/Wayland while audio keeps playing.
      commandLineArgs = "--disable-gpu-memory-buffer-video-frames";
    })
    wezterm
    (pkgs.callPackage ../../modules/nixos/immersed.nix {})
    (pkgs.callPackage ../../modules/nixos/handy.nix {})
    wtype # Wayland text injection used by Handy
    # Emacs
    emacs-pgtk # -pgtk is required for Wayland
    cmigemo
    enchant
    nuspell
    hunspellDicts.en_US-large
    wl-clipboard # Required to fix broken clipboard
    # GnuPG
    gnupg
    pinentry-gtk2
    pcsc-tools
    pcsclite
    # YubiKey
    pam_u2f
    yubioath-flutter
    # Local LLM
    (pkgsUnstable.callPackage ../../modules/nixos/llama-cpp.nix {})
    llama-swap
    lmstudio
    warp-terminal
    # Server management
    k0sctl
    kubectl
    # Etc
    libnotify
    protonmail-bridge
    zoom-us
  ];

  # Fonts
  fonts.packages = [
    pkgs.hackgen-nf-font
    pkgs.udev-gothic-nf
    pkgs.noto-fonts-cjk-sans
    pkgs.noto-fonts-cjk-serif
    pkgs.noto-fonts-color-emoji
    pkgs.font-awesome
  ];

  # GnuPG and smartcard
  services.pcscd.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?

  nixpkgs.config.allowBroken = true;
  boot.kernelModules = [
    "r8125"
    # Virtual camera for Immersed
    "v4l2loopback"
    # Fan RPM/PWM from the ITE Super I/O chip
    "it87"
  ];
  boot.extraModulePackages = with config.boot.kernelPackages; [
    r8125
    # Virtual camera for Immersed
    v4l2loopback
    it87
  ];
  # ACPI claims the Super I/O range on Gigabyte boards
  boot.extraModprobeConfig = "options it87 ignore_resource_conflict=1";
  # Drives the it87 PWM headers
  programs.coolercontrol.enable = true;
  # Writable copy so the daemon and GUI can still save; rebuilds reset it
  environment.etc."coolercontrol/config.toml" = {
    source = ./desktop_coolercontrol.toml;
    mode = "0644";
  };
  systemd.services.coolercontrold.restartTriggers = [ ./desktop_coolercontrol.toml ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  # switch-to-configuration stops changed user units; stopping these uwsm
  # units ends the whole graphical session via wayland-session-shutdown.target.
  # Environment is forced empty so the drop-in doesn't override the session PATH.
  systemd.user.services = lib.genAttrs [
    "wayland-session-bindpid@"
    "wayland-wm@"
    "wayland-wm-env@"
    "wayland-session-waitenv"
    "wayland-wm-app-daemon"
  ] (_: {
    restartIfChanged = false;
    environment = lib.mkForce { };
  });

  # getty is used for bypassing user login window compositor selection.
  # It's because this machine is used by a only single human user and the
  # login process is protected by the LUKS passphrase input process.
  # Login shell profile is expected to execute compositor after auto login.
  # Greeetd can directly execute compositor, e.g., Hyprland, without login shell,
  # but it couldn't work  with uwsm, which can provide environmental variables.
  services.getty.autologinOnce = true;
  services.getty.autologinUser = "${username}";

  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-gtk
        fcitx5-mozc
      ];
    };
  };

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # JBL Pebbles reports a bogus dB range (0 dB .. +3.9 dB over its whole
    # hardware scale), so dB-based volume mapping is silent below ~87%.
    wireplumber.extraConfig."51-jbl-pebbles-ignore-db" = {
      "monitor.alsa.rules" = [
        {
          matches = [
            { "device.name" = "~alsa_card.usb-Harman_International_Industries_JBL_Pebbles.*"; }
          ];
          actions.update-props = {
            "api.alsa.ignore-dB" = true;
          };
        }
      ];
    };
  };

  # Podman
  virtualisation.containers.enable = true;
  virtualisation = {
    podman = {
      enable = true;

      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;

      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
  };

  hardware.nvidia-container-toolkit.enable = true;

  environment.etc = {
    "containers/registries.conf.d/01-dockerhub.conf".text = ''
      unqualified-search-registries=["docker.io"]
    '';

    # Generated with the following
    # $ nix-shell -p nvidia-container-toolkit
    # $ nvidia-ctk cdi generate --output ./desktop_nvidia.yaml
    "cdi/nvidia.yaml".source = ./desktop_nvidia.yaml;
  };

  # Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        # Shows battery charge of connected devices on supported
        # Bluetooth adapters. Defaults to 'false'.
        Experimental = true;
        # When enabled other devices can connect faster to us, however
        # the tradeoff is increased power consumption. Defaults to
        # 'false'.
        FastConnectable = true;
      };
      Policy = {
        # Enable all controllers when they are found. This includes
        # adapters present on start as well as adapters that are plugged
        # in later on. Defaults to 'true'.
        AutoEnable = true;
      };
    };
  };

  services.blueman.enable = true;

  # The Loop120 receivers advertise KEY_POWER on their HID interface, so logind
  # treats headset button presses as the power button.
  # https://github.com/assazzin/shokz-opencomm2-uc-linux-power-button-fix
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "shokz-opencomm2-udev-rules";
      destination = "/etc/udev/rules.d/69-shokz-no-power-switch.rules";
      text = ''
        ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_VENDOR_ID}=="3511", ENV{ID_MODEL_ID}=="2ef2|2f06", ENV{ID_INPUT_KEY}="0"
      '';
    })
    # Keychron Link receivers wake the PC from S3 with no user input.
    (pkgs.writeTextFile {
      name = "keychron-link-no-wakeup-udev-rules";
      destination = "/etc/udev/rules.d/70-keychron-link-no-wakeup.rules";
      text = ''
        ACTION=="add", SUBSYSTEM=="usb", DRIVER=="usb", ATTR{idVendor}=="3434", ATTR{idProduct}=="d026", ATTR{power/wakeup}="disabled"
      '';
    })
  ];

  # Hyprlock
  security.pam.services.hyprlock = {
    u2fAuth = true;
  };

  # Enable PCManFM USB automounting
  services.gvfs.enable = true;

  # Flatpak
  services.flatpak.enable = true;
  systemd.services.flatpak-repo = {
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.flatpak ];
    script = ''
      flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    '';
  };

  # Waydroid
  virtualisation.waydroid.enable = true;

  # Steam
  programs.steam = {
    enable = true;
  };

  # /etc/hosts
  networking.extraHosts =
    ''
    # Don't access time eaters
    127.0.0.1 minesweeper.online
    127.0.0.1 captown.capcom.com
    127.0.0.1 www.play-minesweeper.com
    127.0.0.1 cardgames.io
    127.0.0.1 minesweeperonline.com
    127.0.0.1 www.247minesweeper.com
    127.0.0.1 poki.com
    127.0.0.1 mineswifter.com
    127.0.0.1 danielben.itch.io
    127.0.0.1 dragonsweeper.com
    127.0.0.1 www.studiok-i.net
    127.0.0.1 syougi.qinoa.com
    127.0.0.1 lishogi.org
    127.0.0.1 www.afsgames.com
    127.0.0.1 sdin.jp
    127.0.0.1 tetr.io
    127.0.0.1 play.tetris.com
    127.0.0.1 unityroom.com
    127.0.0.1 www.crazygames.com
    127.0.0.1 www.web-jong.com
    127.0.0.1 qpon.fun
    127.0.0.1 xn--fhqz97e6j2aqxg.com
    127.0.0.1 www.programmingmat.jp
    127.0.0.1 shogi.yuki-lab.com
    127.0.0.1 online-shogi.com
    127.0.0.1 p-game.jp
    127.0.0.1 sudoku.com
    127.0.0.1 numpre7.com
    '';

  # Enable printers
  services.printing.enable = true;
  services.printing.drivers = [
    (pkgs.callPackage ../../modules/nixos/cndrvcups-lt.nix {})
  ];

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # VOICEVOX Editor (Electron)
      glib
      nss
      nspr
      dbus
      atk
      gtk3
      pango
      cairo
      libx11
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      libgbm
      expat
      libxcb
      libxkbcommon
      alsa-lib
      # Printer
      cups
    ];
  };
}
