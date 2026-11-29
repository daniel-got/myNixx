{ pkgs, lib, ... }: {

  # ──────────────────────────────────────────────────────────────────────────
  # NEOVIM
  #
  # extraPackages = binary yang di-inject langsung ke PATH wrapper nvim.
  # Ini memastikan LSP, formatter, dan compiler selalu tersedia bahkan jika
  # nvim dijalankan dari luar shell (contoh: GUI launcher, launchd, dll).
  #
  # Mason dimatikan (lihat docs/adr/0001) — semua tool WAJIB ditambah di sini.
  # ──────────────────────────────────────────────────────────────────────────
  programs.neovim = {
    enable        = true;
    defaultEditor = true;
    viAlias       = true;
    vimAlias      = true;
    withRuby      = false;
    withPython3   = true;

    extraPackages = with pkgs; [
      # ── Core ─────────────────────────────────────────────────────────
      gcc
      gnumake
      nodejs_22     # Copilot, markdown-preview, banyak LSP
      ripgrep       # Telescope / fzf-lua
      fd            # file searching
      unzip
      tree-sitter   # parser core
      imagemagick   # snacks.image (render gambar di terminal)
      lazygit       # Snacks.lazygit
      fzf

      # ── C / C++ ────────────────────────────────────────────────────────
      clang-tools   # clangd, clang-tidy, clang-format

      # ── Lua & Shell ──────────────────────────────────────────────────
      lua-language-server
      stylua
      shfmt
      shellcheck
      bash-language-server

      # ── TypeScript / JavaScript / Web / CSS / JSON ───────────────────
      vtsls
      tailwindcss-language-server
      vscode-langservers-extracted  # html, css, json, eslint
      emmet-language-server
      prettier
      vscode-js-debug

      # ── Python ───────────────────────────────────────────────────────
      python3Packages.pynvim  # Python provider Neovim
      pyright
      ruff
      python3Packages.debugpy

      # ── Go ───────────────────────────────────────────────────────────
      go
      gopls
      delve
      gofumpt
      gotools        # goimports
      golangci-lint

      # ── PHP / Laravel ────────────────────────────────────────────────
      php
      intelephense
      phpPackages.php-cs-fixer
      phpPackages.php-codesniffer
      blade-formatter

      # ── Java ─────────────────────────────────────────────────────────
      jdk21
      jdt-language-server
      google-java-format
      vscode-extensions.vscjava.vscode-java-debug
      vscode-extensions.vscjava.vscode-java-test

      # ── Markdown / LaTeX / SQL / TOML ────────────────────────────────
      marksman
      markdownlint-cli2
      markdown-toc
      texlab
      sqlfluff
      taplo
    ];
  };

  # Cegah Home Manager agar tidak mencoba membuat file init.lua
  # Ini membiarkan LazyVim Anda tetap utuh dan tidak tertimpa!
  xdg.configFile."nvim/init.lua".enable = lib.mkForce false;
}
