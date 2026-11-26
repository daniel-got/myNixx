{ pkgs, ... }: {

  programs.zsh = {
    enable               = true;
    enableCompletion     = true;
    autosuggestion.enable      = true;
    syntaxHighlighting.enable  = true;

    # ── Aliases ─────────────────────────────────────────────────────────
    # ls/ll/lt disediakan oleh programs.eza (lihat packages.nix)
    shellAliases = {
      pma         = "php -S localhost:8000 -t /opt/homebrew/share/phpmyadmin";
      pg_ctl      = "${pkgs.postgresql_17}/bin/pg_ctl";
      pg-start    = "${pkgs.postgresql_17}/bin/pg_ctl -l $PGDATA/server.log start";
      pg-stop     = "${pkgs.postgresql_17}/bin/pg_ctl stop";
      pg-status   = "${pkgs.postgresql_17}/bin/pg_ctl status";
      pg-restart  = "${pkgs.postgresql_17}/bin/pg_ctl -l $PGDATA/server.log restart";
    };

    # ── Oh My Zsh ───────────────────────────────────────────────────────
    oh-my-zsh = {
      enable  = true;
      plugins = [ "git" "sudo" "docker" "web-search" ];
    };

    # ── Extra Init ──────────────────────────────────────────────────────
    # Dijalankan di akhir .zshrc, setelah oh-my-zsh.
    initContent = ''
      # Load Powerlevel10k dari Nix Store (path selalu konsisten)
      source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme

      # ~/.p10k.zsh dikelola Nix (home.file di bawah)
      [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
    '';
  };
  home.file.".p10k.zsh".source = ./dotfiles/p10k/fancy.zsh;
}
