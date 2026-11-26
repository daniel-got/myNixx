{ config, pkgs, ... }: {

  imports = [
    ./packages.nix
    ./zsh.nix
    ./neovim.nix
    ./tmux.nix
    ./git.nix
    ./aerospace.nix
    ./xdg.nix
  ];

  home.stateVersion = "24.05";

  # ──────────────────────────────────────────────────────────────────────────
  # ENV VARIABLES
  # Diset di sini agar semua program (termasuk Neovim GUI) bisa membaca.
  # ──────────────────────────────────────────────────────────────────────────
  home.sessionVariables = {
    PGDATA         = "${config.home.homeDirectory}/.local/share/postgresql";
    JAVA_HOME      = "${pkgs.jdk21}";
    LOMBOK_JAR     = "${pkgs.lombok}/share/java/lombok.jar";
    JAVA_DEBUG_DIR = "${pkgs.vscode-extensions.vscjava.vscode-java-debug}/share/vscode/extensions/vscjava.vscode-java-debug/server";
    JAVA_TEST_DIR  = "${pkgs.vscode-extensions.vscjava.vscode-java-test}/share/vscode/extensions/vscjava.vscode-java-test/server";
    LANG           = "en_US.UTF-8";
    LC_ALL         = "en_US.UTF-8";
  };

  home.sessionPath = [
    "${config.home.homeDirectory}/.local/bin"
    "${pkgs.jdk21}/bin"
  ];

}
