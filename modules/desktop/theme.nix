{
  flake.modules.nixos.theme =
    { lib, palette, ... }:
    {
      # the VT paints its background with colour 0 and bold text with the
      # bright colours, so 0 is base and 15 is text; the rest follow
      # alacritty.nix, with normal text a step dimmer than text, and the accent
      # in blue's slots, since zsh can't reach anything past these 16 here
      console.colors = map (lib.removePrefix "#") (
        with palette;
        [
          base
          red
          green
          yellow
          accent
          mauve
          teal
          subtext1
          surface2
          red
          green
          yellow
          accent
          mauve
          teal
          text
        ]
      );
    };

  flake.modules.homeManager.theme =
    {
      config,
      lib,
      pkgs,
      palette,
      ...
    }:
    let
      accent = palette.accentName;
      capitalize = s: lib.toUpper (lib.substring 0 1 s) + lib.substring 1 (-1) s;

      # Catppuccin's "dark" cursor (base fill, text outline) with the outline
      # swapped for the accent: a dark cursor with a lavender edge. Built from
      # the same source as pkgs.catppuccin-cursors, but only this one variant.
      cursorName = "catppuccin-mocha-dark-${accent}-cursors";
      cursorTheme = pkgs.stdenvNoCC.mkDerivation {
        pname = cursorName;
        inherit (pkgs.catppuccin-cursors) version src nativeBuildInputs;

        postPatch = ''
          patchShebangs .
          substituteInPlace src/templates/svgs.tera \
            --replace-fail 'set border = flavor.colors["text"]' 'set border = flavor.colors["${accent}"]'
        '';

        buildPhase = ''
          runHook preBuild
          just build mocha dark
          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall
          mkdir -p $out/share/icons
          cp -r dist/catppuccin-mocha-dark-cursors $out/share/icons/${cursorName}
          sed -i 's/^Name=.*/Name=Catppuccin Mocha Dark ${capitalize accent}/' \
            $out/share/icons/${cursorName}/index.theme
          runHook postInstall
        '';
      };
    in
    {
      home.pointerCursor = {
        enable = true;
        name = cursorName;
        package = cursorTheme;
        size = 24;

        gtk.enable = true;
        x11.enable = true;
      };

      gtk = {
        enable = true;
        iconTheme = {
          name = "Papirus-Dark";
          package = pkgs.catppuccin-papirus-folders.override {
            flavor = "mocha";
            inherit accent;
          };
        };
        theme = {
          package = pkgs.catppuccin-gtk.override {
            variant = "mocha";
            accents = [ accent ];
          };
          name = "catppuccin-mocha-${accent}-standard";
        };

        gtk3.extraConfig = {
          gtk-application-prefer-dark-theme = 1;
        };

        gtk4 = {
          # no longer inherited from gtk.theme as of stateVersion 26.05
          theme = config.gtk.theme;
          extraConfig.gtk-application-prefer-dark-theme = 1;
        };
      };

      # Exposed via xdg-desktop-portal as org.freedesktop.appearance color-scheme;
      # Firefox/LibreWolf use it for native popups (context menus) on Wayland.
      dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

      qt = {
        enable = true;
        platformTheme.name = "qtct";
        style.name = "kvantum";
      };

      home.packages = with pkgs; [
        libsForQt5.qtstyleplugin-kvantum
        kdePackages.qtstyleplugin-kvantum
        libsForQt5.qt5ct
        kdePackages.qt6ct
        (catppuccin-kvantum.override {
          inherit accent;
          variant = "mocha";
        })
      ];

      xdg.configFile."Kvantum/kvantum.kvconfig".source =
        (pkgs.formats.ini { }).generate "kvantum.kvconfig"
          {
            General.theme = "Catppuccin-Mocha-${capitalize accent}";
          };
    };
}
