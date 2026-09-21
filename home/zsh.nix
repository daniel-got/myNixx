{ pkgs, ... }: {

  programs.zsh = {
    enable               = true;
    enableCompletion     = true;
    autosuggestion.enable      = true;
    syntaxHighlighting.enable  = true;

    # ── Aliases ─────────────────────────────────────────────────────────
    shellAliases = {
      ls = "eza --icons";
      ll = "eza -l --icons --git -a";
      lt = "eza --tree --level=2 --icons";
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

      # Load config p10k jika ada (dibuat oleh `p10k configure`, tidak dikelola Nix)
      [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

#       export PATH="$HOME/.local/bin:/opt/homebrew/opt/postgresql@18/bin:$PATH"
#       export PG_NIX_PATH="/nix/store/vp1q6bggwbzhzz6fkwsnzrnxn58n85n3-postgresql-17.9/bin/pg_ctl"
# export PG_DATA_PATH="$HOME/.local/share/postgresql"

    export PG_DATA_PATH="$HOME/.local/share/postgresql"
alias pg-start=" $PG_DATA_PATH -l $PG_DATA_PATH/server.log start"
alias pg-stop="pg_ctl -D $PG_DATA_PATH stop"
alias pg-restart="pg_ctl -D $PG_DATA_PATH -l $PG_DATA_PATH/server.log restart"

    '';
  };
  home.file.".p10k.zsh".source = ./dotfiles/p10k/fancy.zsh;
}
