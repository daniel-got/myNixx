{ pkgs, ... }: {

  # Tool CLI yang punya modul Home Manager diaktifkan di sini,
  # sehingga paket + integrasi zsh-nya dikelola otomatis (jangan taruh lagi di home.packages).
  programs = {
    fzf     = { enable = true; enableZshIntegration = true; };
    eza     = { enable = true; enableZshIntegration = true; icons = "auto"; git = true; };
    bat.enable     = true;
    yazi           = { enable = true; enableZshIntegration = true; shellWrapperName = "y"; };
    gh.enable      = true;
    lazygit.enable = true;
    zoxide         = { enable = true; enableZshIntegration = true; options = [ "--cmd cd" ]; };
  };

  home.packages = with pkgs; [

    # ── 1. Shell Utils & Search ───────────────────────────────────────────
    zsh-powerlevel10k  # tema zsh (di-source di zsh.nix)
    ripgrep            # rg — grep yang cepat
    fd                 # find yang lebih enak
    tldr               # ringkasan man page
    wget
    curl
    unzip
    glow               # render markdown di terminal
    fastfetch
    aria2
    smartmontools

    # ── 2. Golang (go tetap di sini untuk CLI terminal; gopls, delve, dll di neovim.nix) ──
    go

    # ── 3. Node.js / Web ──────────────────────────────────────────────────
    nodejs_22
    yarn
    pnpm

    # ── 4. PHP ────────────────────────────────────────────────────────────
    php

    # ── 5. Python ─────────────────────────────────────────────────────────
    python3

    # ── 6. C / C++ ────────────────────────────────────────────────────────
    gcc
    gnumake
    cmake
    platformio

    # ── 8. Java Stack ─────────────────────────────────────────────────────
    jdk21               # JDK 21 LTS — runtime + compiler (javac, java)
    google-java-format  # formatter resmi gaya Google
    lombok              # @Getter, @Setter, @Builder, dll

    # ── 9. Linux-like Tools ───────────────────────────────────────────────
    coreutils
    btop                # monitor sistem
    jq                  # JSON processor
    p7zip

    # ── 10. Fun / Media ───────────────────────────────────────────────────
    ffmpeg

    # ── 11. Database ──────────────────────────────────────────────────────
    openssl
    zlib
    lazysql

    # ── 12. Web Dev ───────────────────────────────────────────────────────
    posting
    drawio
    redis

    #- 13. brews
    mas
    phpPackages.composer
    tea
    ghostscript
    postgresql_17

    #── 14. DevOps ────────────────────────────────────────────────────────
    podman              # container engine (Docker-compatible, rootless)
    podman-compose      # multi-container orchestration

    # 15. latex
    texliveFull

  ];

}
