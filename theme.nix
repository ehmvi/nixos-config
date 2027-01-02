# theme.nix : colonne vertébrale colorimétrique, sélection par variant.
#
# `variant` est le SEUL knob qui retourne toute la machine :
#   "st-catherine"  -> noir lie-de-vin + or drape, la sainte catherine de marinari (games)
#   "lesende"       -> clair : bleu de papier peint + rose pivoine, la liseuse de corinth (sommei)
#
# `mauve` est le SLOT accent (or en st-catherine, rose pivoine en lesende), pas une couleur fixe.
# les palettes partagent les mêmes 26 clés sémantiques (convention catppuccin) par contrat,
# donc tout consommateur qui interpole `theme.palette.<clé>` se rethème automatiquement.
#
# tout est fixe a la construction : les fichiers natifs de config/ portent des
# marqueurs @cle@ que `render` remplace (voir en bas).
#
# appele par host dans flake.nix et threade partout comme specialArg `theme`.
{
  variant, # "st-catherine" | "lesende" | "remilia" | "flandre"
}:
let
  # nom affiche dans les selecteurs de theme (zed, kde). les variants sans nom propre
  # gardent "theme.nix" : le choix fait dans zed survit alors a un changement de variant.
  title = if variant == "st-catherine" then "St Catherine" else "theme.nix";

  # lesende est clair : zed suit cette valeur. le mode clair de macos
  # est fixe dans hosts/sommei.
  appearance = if variant == "lesende" then "light" else "dark";

  palettes = {
    # st-catherine : sainte catherine d'onorio marinari (hosts/games/wallpaper.jpg).
    # couleurs prises dans le tableau, pas dans matugen : sa sortie (#f8bb71 sur brun-noir)
    # ne garde rien du tableau.
    # fonds = les ombres lie-de-vin, accent = l'or du drape, red = le cramoisi de la robe
    # et des arabesques du fauteuil (erreurs uniquement), bleu = le ciel de la fenetre,
    # texte = les pages du livre.
    st-catherine = {
      rosewater = "#f1dccb"; # carnation, pale
      flamingo = "#edc0ae"; # joue
      pink = "#e39a86"; # etoffe rose sous la couronne
      mauve = "#d9b64a"; # ACCENT : or du drape
      red = "#e0503f"; # cramoisi eclairci : rare, erreurs / danger uniquement
      maroon = "#e8988a"; # rouge doux
      peach = "#d0743c"; # frange du fauteuil
      yellow = "#e29a4a"; # ambre orange, avertissements / idle (distinct de l'or)
      green = "#a8b06a"; # olive du drape a l'ombre, succes
      teal = "#eed48a"; # or pale, lumiere sur le drape (liens)
      sky = "#bccbe0"; # ciel pale
      sapphire = "#7d8fae"; # montagne
      blue = "#9bb0d2"; # ciel, structure / dossiers / liens externes
      lavender = "#cdaeb2"; # manche, gris-rose
      text = "#f0e6d2"; # page du livre, texte vif (survol, titres)
      subtext1 = "#d3c6b5"; # page a l'ombre, texte courant
      subtext0 = "#a08f8e"; # icones et texte sourd
      overlay2 = "#8a787a";
      overlay1 = "#746468"; # commentaires, heures
      overlay0 = "#4d3d42"; # bordure de panneau actif
      surface2 = "#392c31";
      surface1 = "#2d2227"; # selection
      surface0 = "#22191d"; # bordure au repos
      base = "#171014"; # ombre lie-de-vin, fond
      mantle = "#110b0f";
      crust = "#0a0608";
    };

    # lesende : die lesende de lovis corinth, 1911 (hosts/sommei/wallpaper.jpg).
    # variant clair. les surfaces prennent le bleu du papier peint, eclairci ; l'encre est
    # l'aubergine des cheveux. accent = les pivoines, bleu = le cobalt du col et de la
    # manche. accents assombris par rapport au tableau : 4.5:1 au moins sur base.
    # red = le coquelicot, erreurs uniquement.
    lesende = {
      rosewater = "#4e4147"; # ombre de l'oreiller
      flamingo = "#8f4a44"; # carnation
      pink = "#9c4a63"; # petale
      mauve = "#93365c"; # ACCENT : rose pivoine
      red = "#b02a1c"; # vermillon du coquelicot, erreurs uniquement
      maroon = "#9a4238"; # rayures de la nappe
      peach = "#9a5010"; # fleur orange
      yellow = "#7d5a12"; # ocre de la reliure, avertissements
      green = "#3d6442"; # tige et coussin, succes
      teal = "#1c6070"; # dos du livre (liens)
      sky = "#3c6484"; # papier peint dans l'ombre
      sapphire = "#44618a"; # carreaux de la couverture
      blue = "#2d539b"; # cobalt du col, structure / dossiers
      lavender = "#6b4a80"; # reflets violets de la robe
      text = "#211a26"; # cheveux, encre profonde
      subtext1 = "#37303f"; # encre courante
      subtext0 = "#545467"; # encre sourde, libelles
      overlay2 = "#5d5f74";
      overlay1 = "#686d83"; # commentaires, heures
      overlay0 = "#95a2ba"; # filets
      surface2 = "#b3c1d7"; # separateur marque
      surface1 = "#c8d3e4"; # selection / survol
      surface0 = "#d8e0ec"; # panneau, bordure au repos
      base = "#e8edf3"; # blanc bleute des volutes, fond
      mantle = "#dfe6ef";
      crust = "#d0d9e7";
    };

    remilia = {
      rosewater = "#ffe4ed";
      flamingo = "#ffb5c5";
      pink = "#ff98a9";
      mauve = "#ff7088"; # accent principal
      red = "#ff3b5c"; # rouge vif, erreurs
      maroon = "#ff6975";
      peach = "#ff9c82";
      yellow = "#ffc586"; # ambre, avertissements
      green = "#88d4b2"; # vert sauge, succes
      teal = "#9ed8cf";
      sky = "#a3d2f7";
      sapphire = "#8ea7eb";
      blue = "#9da8f5";
      lavender = "#b9b3ff";
      text = "#fff0f2";
      subtext1 = "#c3b4d2";
      subtext0 = "#b298bb";
      overlay2 = "#8e749b";
      overlay1 = "#69415e";
      overlay0 = "#47304a";
      surface2 = "#33213b";
      surface1 = "#291d38";
      surface0 = "#20172d";
      base = "#100d1c";
      mantle = "#0b0917";
      crust = "#090919";
    };

    flandre = {
      rosewater = "#ffe4dc";
      flamingo = "#ffb3be";
      pink = "#e894a8";
      mauve = "#f5c85b"; # accent principal, or
      red = "#ff3855"; # rubis, erreurs
      maroon = "#ff6173";
      peach = "#ff9c66";
      yellow = "#ff8c4c"; # cristal orange, avertissements
      green = "#72d69b"; # emeraude, succes
      teal = "#6fd8dc";
      sky = "#7cc4fa";
      sapphire = "#74a6f2";
      blue = "#89a5ff";
      lavender = "#b79eff";
      text = "#fff3ea";
      subtext1 = "#cbb2b9";
      subtext0 = "#b89ba4";
      overlay2 = "#9d7783";
      overlay1 = "#734754";
      overlay0 = "#522e3b";
      surface2 = "#3d232d";
      surface1 = "#311c24";
      surface0 = "#26161c";
      base = "#160c10";
      mantle = "#0f080b";
      crust = "#0b0508";
    };
  };

  # les 16 couleurs ANSI par variant (index 0..15 : black, red, green, yellow, blue,
  # magenta, cyan, white, puis les 8 bright).
  terminal16 = {
    # st-catherine : magenta = rose ancien, cyan = gris-vert de la manche (pas de vrai
    # cyan dans le tableau). le jaune est l'or de l'accent.
    st-catherine = [
      "#2d2227"
      "#e0503f"
      "#a8b06a"
      "#d9b64a"
      "#9bb0d2"
      "#cf94a6"
      "#a3bcb0"
      "#d3c6b5"
      "#746468"
      "#ee7a66"
      "#c1c88a"
      "#eed48a"
      "#bccbe0"
      "#e3b3c0"
      "#c1d4ca"
      "#f0e6d2"
    ];
    # lesende : encre sur bleu pale. white = surface2, pour les fonds. magenta = prune, entre la pivoine et les reflets de la robe.
    lesende = [
      "#37303f"
      "#b02a1c"
      "#3d6442"
      "#7d5a12"
      "#2d539b"
      "#8a3a72"
      "#1c6070"
      "#b3c1d7"
      "#545467"
      "#b5412f"
      "#477049"
      "#86631c"
      "#3f66ad"
      "#994a80"
      "#2c6c7c"
      "#c8d3e4"
    ];
    remilia = [
      "#291d38"
      "#ff3b5c"
      "#88d4b2"
      "#ffc586"
      "#9da8f5"
      "#ff7088"
      "#9ed8cf"
      "#c3b4d2"
      "#8e749b"
      "#ff6975"
      "#9de3c1"
      "#ffd3a3"
      "#b0b9ff"
      "#ff98a9"
      "#b5e6df"
      "#fff0f2"
    ];
    flandre = [
      "#311c24"
      "#ff3855"
      "#72d69b"
      "#f5c85b"
      "#89a5ff"
      "#e894a8"
      "#6fd8dc"
      "#cbb2b9"
      "#9d7783"
      "#ff6173"
      "#8de6b1"
      "#ffe08a"
      "#a5bcff"
      "#ffb3be"
      "#92e8eb"
      "#fff3ea"
    ];
  };

  accent = "mauve"; # le SLOT accent (or en st-catherine, rose pivoine en lesende)
  palette = palettes.${variant};
  ansi16 = terminal16.${variant};

  # "#rrggbb" -> "r,g,b" (format des couleurs kde)
  hexDigits = {
    "0" = 0;
    "1" = 1;
    "2" = 2;
    "3" = 3;
    "4" = 4;
    "5" = 5;
    "6" = 6;
    "7" = 7;
    "8" = 8;
    "9" = 9;
    "a" = 10;
    "b" = 11;
    "c" = 12;
    "d" = 13;
    "e" = 14;
    "f" = 15;
  };
  byte =
    c: i: hexDigits.${builtins.substring i 1 c} * 16 + hexDigits.${builtins.substring (i + 1) 1 c};
  rgb = c: "${toString (byte c 1)},${toString (byte c 3)},${toString (byte c 5)}";

  # couleurs nommees pour `render` : les 26 cles, `accent`, et ansi0 .. ansi15
  named =
    palette
    // {
      accent = palette.${accent};
    }
    // builtins.listToAttrs (
      builtins.genList (i: {
        name = "ansi${toString i}";
        value = builtins.elemAt ansi16 i;
      }) 16
    );
  names = builtins.attrNames named;
in
{
  inherit
    variant
    title
    appearance
    accent
    palette
    ansi16

    ;
  accentHex = palette.${accent};

  # lit un fichier natif et remplace ses marqueurs par la palette du variant :
  #   @cle@     -> "#rrggbb"   (ex. @base@, @accent@, @ansi4@)
  #   @cle.hex@ -> "rrggbb"    (sans diese, ex. hyprland ou spicetify)
  #   @cle.rgb@ -> "r,g,b"     (kde)
  #   @variant@ -> nom du variant
  #   @title@   -> nom affiche ("St Catherine", sinon "theme.nix")
  #   @appearance@ -> "light" ou "dark"
  # le fichier reste lisible tel quel dans config/, nix ne fait que remplir les trous.
  render =
    path:
    builtins.replaceStrings
      (
        map (n: "@${n}@") names
        ++ map (n: "@${n}.hex@") names
        ++ map (n: "@${n}.rgb@") names
        ++ [
          "@variant@"
          "@title@"
          "@appearance@"
        ]
      )
      (
        map (n: named.${n}) names
        ++ map (n: builtins.substring 1 6 named.${n}) names
        ++ map (n: rgb named.${n}) names
        ++ [
          variant
          title
          appearance
        ]
      )
      (builtins.readFile path);
}
