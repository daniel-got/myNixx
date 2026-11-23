{ pkgs, lib, ... }: {

  # ──────────────────────────────────────────────────────────────────────────
  # NEOVIM
  #
  # extraPackages = binary yang di-inject langsung ke PATH wrapper nvim.
  # Ini memastikan LSP, formatter, dan compiler selalu tersedia bahkan jika
  # nvim dijalankan dari luar shell (contoh: GUI launcher, launchd, dll).
  # ──────────────────────────────────────────────────────────────────────────
  programs.neovim = {
    enable        = true;
    defaultEditor = true;
    viAlias       = true;
    vimAlias      = true;
    withRuby      = false;
    withPython3   = true;

    extraPackages = with pkgs; [
      # Core build deps (Treesitter compile parser, Mason)
      gcc
      gnumake
      nodejs_22     # Copilot, Mason, banyak LSP
      ripgrep       # Telescope / fzf-lua
      fd            # file searching
      unzip         # Mason
      tree-sitter   # parser core

      # ── Dependencies tambahan dari checkhealth ───────────────────────
      luarocks      # Untuk lazy.nvim rocks & mason
      cargo         # Untuk mason (install tool berbasis Rust)
      imagemagick   # Untuk snacks.image (render gambar di terminal)
      python3Packages.pip    # Agar mason bisa install tool Python
      python3Packages.pynvim # Untuk fitur Python provider di Neovim

      # ── Java Stack untuk Neovim ────────────────────────────────────────
      jdt-language-server  # JDTLS — dipanggil nvim-jdtls
      jdk21                # Java runtime yang dipakai jdtls
      google-java-format   # conform.nvim format-on-save

      # ── PHP / Laravel Stack ────────────────────────────────────────────
      blade-formatter      # Untuk format file blade tanpa npm

      #latec
      texlab
    ];
  };

  # Cegah Home Manager agar tidak mencoba membuat file init.lua
  # Ini membiarkan LazyVim Anda tetap utuh dan tidak tertimpa!
  xdg.configFile."nvim/init.lua".enable = lib.mkForce false;
}
