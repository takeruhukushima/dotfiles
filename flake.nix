{
  description = "fukushimatakeru's modern dotfiles (Single File Edition)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-claude-code.url = "github:ryoppippi/nix-claude-code";
    flake-parts.url = "github:hercules-ci/flake-parts";
    dupin.url = "github:dupinapp/dupin";
    tangled.url = "git+https://tangled.org/tangled.org/core";
  };

  outputs = inputs@{ flake-parts, nixpkgs, home-manager, nix-claude-code, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      
      systems = [ "aarch64-darwin" "x86_64-linux" ];

      # 1. 便利な適用コマンド「nix run .#switch」の定義
      perSystem = { pkgs, ... }: {
        apps.switch = {
          type = "app";
          program = toString (pkgs.writeShellScript "hm-switch" ''
            echo "Home Managerの設定を適用します..."
            nix run nixpkgs#home-manager -- switch --flake .
            echo "完了しました！"
          '');
        };
      };

      # 2. システム全体の設定
      flake = let
        # ★ここが home.nix の代わり！ MacとWSLで共通のアプリ設定を変数化
        commonHome = { pkgs, ... }: {
          imports = [ inputs.tangled.homeManagerModules.cli ];
          home.stateVersion = "24.05";
          home.packages = [
            pkgs.git
            pkgs.ripgrep
            pkgs.direnv
            pkgs.nix-direnv
            pkgs.opencode
            pkgs.claude-code
            pkgs.python3
            pkgs.uv
            pkgs.nodejs
            pkgs.pnpm
          ];
          programs.home-manager.enable = true;
          programs.tangled.enable = true;
        };
      in {
        homeConfigurations = {
          
          # Mac向けエントリーポイント
          "fukushimatakeru" = home-manager.lib.homeManagerConfiguration {
            pkgs = import nixpkgs {
              system = "aarch64-darwin";
              config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "claude" ];
              overlays = [ nix-claude-code.overlays.default ];
            };
            modules = [
              commonHome # 上の共通設定を読み込む
              inputs.dupin.homeManagerModules.default
              {
                home.username = "fukushimatakeru";
                home.homeDirectory = "/Users/fukushimatakeru";

                # Dupin（ランチャー）をログイン時に launchd で常駐させる
                # settings は空のまま: ~/.config/dupin/config.toml は Nix 管理外で Settings から編集可能
                programs.dupin = {
                  enable = true;
                  launchd.enable = true;
                };
              }
            ];
          };

          # WSL(Linux)向けエントリーポイント
          "fukushimatakeru-wsl" = home-manager.lib.homeManagerConfiguration {
            pkgs = import nixpkgs {
              system = "x86_64-linux";
              config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "claude" ];
              config.permittedInsecurePackages = [ "openclaw-2026.6.11" ];
              overlays = [ nix-claude-code.overlays.default ];
            };
            modules = [
              commonHome # まったく同じ共通設定を使い回す
              {
                home.username = "fukushimatakeru";
                home.homeDirectory = "/home/fukushimatakeru";
              }
            ];
          };

        };
      };
    };
}
