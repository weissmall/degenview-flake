{
  description = "DegenView trading terminal";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
    in
    {
      packages = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };

          version = "0.6.0-rc.44";
          release =
            {
              x86_64-linux = {
                arch = "x64";
                hash = "sha256-gGRY7BYFCAwvVnFI+bN8MAthgi897OJbroiFsBH/7zo=";
              };
              aarch64-linux = {
                arch = "arm64";
                hash = "sha256-ufdqNwgKo0p7iKRQvBenBODea5Ss0BStJDYDoOptZcY=";
              };
            }
            .${system};

          degenview = pkgs.stdenv.mkDerivation {
            pname = "degenview";
            inherit version;

            src = pkgs.fetchurl {
              url = "https://github.com/degenview/degenview/releases/download/v${version}/DegenView-v${version}-linux-${release.arch}.tar.gz";
              inherit (release) hash;
            };

            nativeBuildInputs = with pkgs; [
              autoPatchelfHook
              makeWrapper
            ];

            buildInputs = with pkgs; [
              stdenv.cc.cc.lib
              libglvnd
              vulkan-loader
              wayland
              libxkbcommon
              libxcb
            ];

            sourceRoot = ".";
            dontBuild = true;
            dontStrip = true;

            installPhase = ''
              runHook preInstall

              install -Dm755 degenview "$out/bin/degenview"
              install -Dm644 degenview.desktop "$out/share/applications/degenview.desktop"
              substituteInPlace "$out/share/applications/degenview.desktop" \
                --replace-fail 'Exec=degenview' "Exec=$out/bin/degenview"
              install -Dm644 degenview.png "$out/share/pixmaps/degenview.png"
              install -Dm644 -t "$out/share/licenses/degenview" licenses/*

              wrapProgram $out/bin/degenview \
                --prefix LD_LIBRARY_PATH : "${
                  pkgs.lib.makeLibraryPath [
                    pkgs.libglvnd
                    pkgs.vulkan-loader
                    pkgs.wayland
                    pkgs.libxkbcommon
                    pkgs.libxcb
                  ]
                }:/run/opengl-driver/lib"

              runHook postInstall
            '';

            meta = {
              description = "Open-source TradingView alternative";
              homepage = "https://github.com/degenview/degenview";
              license = pkgs.lib.licenses.gpl3Only;
              platforms = systems;
              mainProgram = "degenview";
            };
          };
        in
        {
          inherit degenview;
          default = degenview;
        }
      );
    };
}
