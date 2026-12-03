# theme.nix : colonne vertébrale colorimétrique, sélection par variant.
#
# `variant` est le SEUL knob qui retourne toute la machine :
#   "ramiel"        -> vert-noir + sarcelle, la palette du fond ramiel (defaut)
#   "ramiel-orange" -> brun-noir + orange doux, palette fixe de ehmvi/ramiel (navi)
#   "st-catherine"  -> noir lie-de-vin + or drape, la sainte catherine de marinari (games)
#   "blood"         -> near-black + plum-rose sourd
#   "copland"       -> ambre chaud, tube CRT copland-os (serial experiments lain)
#   "herbanium"     -> clair : velin vieilli + encre sepia de gravure (planches botaniques)
#   "lesende"       -> clair : bleu de papier peint + rose pivoine, la liseuse de corinth (sommei)
#
# `mauve` est le SLOT accent — or en copland, plum-rose en blood — pas une couleur fixe.
# les palettes partagent les mêmes 26 clés sémantiques (convention catppuccin) par contrat,
# donc tout consommateur qui interpole `theme.palette.<clé>` se rethème automatiquement.
#
# deux couches, pas plus :
#   - theme.nix (a la construction) : tout ce qui est statique. les fichiers natifs de
#     config/ portent des marqueurs @cle@ que `render` remplace (voir en bas).
#   - matugen (a l'execution, lance par wayle sur le fond d ecran) : bordures hyprland,
#     rofi, vesktop et la barre wayle. seulement si `dynamic` est vrai : ramiel est
#     justement la sortie de matugen sur Ramiel-wall.png, les deux couches donnent donc
#     les memes couleurs tant que le fond ne change pas.
#
# appele par host dans flake.nix et threade partout comme specialArg `theme`.
{
  variant ? "ramiel", # "ramiel" | "ramiel-orange" | "st-catherine" | "blood" | "copland" | "herbanium" | "lesende"
}:
let
  # variants qui suivent le fond d ecran a l'execution (matugen). les autres restent
  # figes : wayle garde sa palette statique, hyprland et rofi ignorent les fichiers matugen.
  dynamic = variant == "ramiel";

  # nom affiche dans les selecteurs de theme (zed, kde). les variants sans nom propre
  # gardent "theme.nix" : le choix fait dans zed survit alors a un changement de variant.
  title = if variant == "st-catherine" then "St Catherine" else "theme.nix";

  # herbanium et lesende sont clairs : zed suit cette valeur. le mode clair de macos
  # est fixe dans hosts/sommei.
  appearance =
    if
      builtins.elem variant [
        "herbanium"
        "lesende"
      ]
    then
      "light"
    else
      "dark";

  palettes = {
    # ramiel : la palette des themes ramiel (vesktop, obsidian), soit la sortie de
    # matugen (schema sombre, tonal-spot) sur Ramiel-wall.png, plus deux couleurs hors
    # matugen. surfaces vert-noir, accent sarcelle, texte sourd au repos.
    # red = le rouge-orange du core, seule couleur chaude du fond : a garder rare
    # (erreurs, danger, mentions, dnd). yellow = ambre (idle, avertissements).
    # pas de violet dans le fond : lavender est le secondary matugen (gris-vert).
    ramiel = {
      rosewater = "#cde8e0"; # secondary fixe, pale
      flamingo = "#ffdad6"; # on_error_container
      pink = "#ee7a5a"; # core eclairci
      mauve = "#85d6c1"; # ACCENT : primary, sarcelle
      red = "#e8502a"; # core : rare, erreurs / danger uniquement
      maroon = "#ffb4ab"; # error matugen, rouge doux
      peach = "#e18952"; # core et ambre a parts egales
      yellow = "#d9c27a"; # ambre, avertissements / idle
      green = "#85d6c1"; # primary : pas d'autre vert dans le fond, succes = accent
      teal = "#a0f2dd"; # primary fixe (on_primary_container)
      sky = "#cbe6ff"; # tertiary fixe
      sapphire = "#819aad"; # tertiary assombri
      blue = "#aacbe4"; # tertiary, structure / dossiers / liens externes
      lavender = "#b1ccc4"; # secondary
      text = "#dee4e0"; # on_surface, texte vif (survol, titres)
      subtext1 = "#bfc9c4"; # on_surface_variant, texte courant
      subtext0 = "#89938f"; # outline, icones et texte sourd
      overlay2 = "#737d79";
      overlay1 = "#5d6763"; # commentaires, heures (text-5 de vesktop)
      overlay0 = "#3f4946"; # outline_variant, bordure de panneau actif
      surface2 = "#303634"; # surface_container_highest
      surface1 = "#252b29"; # surface_container_high, selection
      surface0 = "#1b211f"; # surface_container, bordure au repos
      base = "#0e1513"; # surface, fond
      mantle = "#090f0e"; # surface_container_lowest
      crust = "#050908";
    };

    # ramiel-orange : palette de ehmvi/ramiel (palettes/orange.css), soit la sortie de
    # matugen (schema sombre, tonal-spot, graine #f08c28) plus deux couleurs hors matugen.
    # fige (dynamic = false) : les surfaces brun-noir et l'accent orange restent stables.
    # red = cramoisi (le rouge-orange de ramiel se perdrait dans l'orange), yellow = ambre.
    ramiel-orange = {
      rosewater = "#ffdcc2"; # secondary fixe, pale
      flamingo = "#ffdad6"; # on_error_container
      pink = "#f16c7d"; # core eclairci
      mauve = "#ffb77c"; # ACCENT : primary, orange doux
      red = "#ec3b52"; # core cramoisi : rare, erreurs / danger uniquement
      maroon = "#ffb4ab"; # error matugen, rouge doux
      peach = "#e37f66"; # core et ambre a parts egales
      yellow = "#d9c27a"; # ambre, avertissements / idle
      green = "#ffb77c"; # primary : meme role que ramiel, succes = accent
      teal = "#ffdcc2"; # primary fixe (on_primary_container)
      sky = "#e1e7b1"; # tertiary fixe
      sapphire = "#959a72"; # tertiary assombri
      blue = "#c4cb96"; # tertiary, structure / dossiers / liens externes
      lavender = "#e3c0a6"; # secondary
      text = "#efe0d6"; # on_surface, texte vif (survol, titres)
      subtext1 = "#d6c3b6"; # on_surface_variant, texte courant
      subtext0 = "#9e8e82"; # outline, icones et texte sourd
      overlay2 = "#87786d";
      overlay1 = "#706257"; # commentaires, heures (text-5 de vesktop)
      overlay0 = "#51443b"; # outline_variant, bordure de panneau actif
      surface2 = "#3c332c"; # surface_container_highest
      surface1 = "#312822"; # surface_container_high, selection
      surface0 = "#261e18"; # surface_container, bordure au repos
      base = "#19120c"; # surface, fond
      mantle = "#140d08"; # surface_container_lowest
      crust = "#0c0805";
    };

    # st-catherine : sainte catherine d'onorio marinari (hosts/games/wallpaper.jpg).
    # couleurs prises dans le tableau, pas dans matugen : sa sortie (#f8bb71 sur brun-noir)
    # se confondrait avec ramiel-orange. fige (dynamic = false).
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

    # copland amber : le tube tachibana labs / copland os. ambre chaud sur noir chaud,
    # un CRT phosphore-P1 analogique. la luminosité porte la hiérarchie, pas la teinte ;
    # rust-red est le seul contraste (erreurs), jaune-vert chaud = « la machine a répondu ».
    copland = {
      rosewater = "#e8d2a8";
      flamingo = "#e0b890";
      pink = "#e0a890";
      mauve = "#ffc24d"; # ACCENT : or vif
      red = "#d9442f"; # rust-red, erreurs / seul contraste
      maroon = "#e85a3a";
      peach = "#e89a4a"; # orange chaud
      yellow = "#f0c860"; # ambre-jaune, avertissements
      green = "#b9c46a"; # jaune-vert chaud, succès
      teal = "#9ab884";
      sky = "#d6bd72";
      sapphire = "#c8a850";
      blue = "#c89a58"; # tan chaud, pas de bleu dans le monde ambre
      lavender = "#d8bd84";
      text = "#d8b25a"; # ambre fg
      subtext1 = "#c4a050";
      subtext0 = "#8a6e34"; # dim
      overlay2 = "#705a28";
      overlay1 = "#5c4a22"; # commentaires
      overlay0 = "#4a3c1c";
      surface2 = "#382e18";
      surface1 = "#28200f"; # sélection / bordure inactive
      surface0 = "#1a1610"; # surface
      base = "#0b0a07"; # bg, noir chaud
      mantle = "#080704";
      crust = "#050402";
    };

    # blood & static (défaut) : near-black avec un accent plum/wine sourd,
    # texte gris-violet doux. atténué depuis le crimson pour rester moody et lain,
    # pas alarmant ; l'accent reste lisible sur la barre sombre.
    # red est réservé aux vraies erreurs.
    blood = {
      rosewater = "#d8ccd4";
      flamingo = "#c8aab8";
      pink = "#c79ab4";
      mauve = "#bf7593"; # ACCENT : plum-rose sourd, prompt/liens/actif
      red = "#c0667e"; # rose-red sourd, erreurs uniquement
      maroon = "#d07e96";
      peach = "#b07e90"; # mauve-pêche sourd
      yellow = "#c4a878"; # ambre sourd, avertissements
      green = "#82a08c"; # sauge sourd, succès
      teal = "#6f9a98";
      sky = "#8c8aa6";
      sapphire = "#9a72a0";
      blue = "#8a7aa6"; # violet-bleu sourd, mots-clés / dossiers / structure
      lavender = "#b09cc0";
      text = "#c2b6c0"; # gris-violet doux fg
      subtext1 = "#a89ca6";
      subtext0 = "#948a98"; # dim mais lisible
      overlay2 = "#6e6470";
      overlay1 = "#4c4450"; # commentaires
      overlay0 = "#3c3442";
      surface2 = "#2a2430";
      surface1 = "#1e1824"; # sélection / bordure inactive
      surface0 = "#151019"; # surface
      base = "#0d0a0e"; # bg, near-black, pointe de violet
      mantle = "#0a070b";
      crust = "#060406";
    };

    # herbanium : planches gravees du 18e siecle (botanique, astronomie). velin vieilli
    # en fond, encre de taille-douce sepia-charbon pour le texte, ocre et vert sauge
    # pour les accents. seul variant clair : les surfaces montent vers le papier,
    # le texte descend vers l'encre. accents assombris pour rester lisibles sur le velin.
    # red = cire a cacheter, erreurs uniquement.
    herbanium = {
      rosewater = "#524638";
      flamingo = "#96584b";
      pink = "#8f4d4a";
      mauve = "#7a5b2e"; # ACCENT : sepia-bronze, terre d'ombre
      red = "#9b3b2c"; # cramoisi cire a cacheter, erreurs uniquement
      maroon = "#8a4236";
      peach = "#9e5e32"; # terre de sienne brulee
      yellow = "#8f6a20"; # ocre ancien, avertissements
      green = "#4a6144"; # vert olive-sauge des planches, succes
      teal = "#3f6359"; # encre vert-de-gris
      sky = "#4a6875";
      sapphire = "#486070";
      blue = "#455d6b"; # ardoise bleu de prusse du graveur, structure / dossiers
      lavender = "#6b5d54"; # taupe chaud, secondaire
      text = "#1e1a14"; # encre profonde
      subtext1 = "#383126"; # encre courante
      subtext0 = "#5e5443"; # encre sourde, libelles
      overlay2 = "#706652";
      overlay1 = "#8a7f68"; # commentaires, heures
      overlay0 = "#a89d84"; # filets, traits de gravure
      surface2 = "#c5ba9f"; # separateur marque
      surface1 = "#d3cab3"; # selection / survol
      surface0 = "#dfd7c3"; # panneau, bordure au repos
      base = "#ebe4d3"; # velin vieilli, fond
      mantle = "#e2dac6"; # velin un peu plus sombre
      crust = "#d6ccb4"; # bord du papier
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
  };

  # les 16 couleurs ANSI par variant (index 0..15 : black, red, green, yellow, blue,
  # magenta, cyan, white, puis les 8 bright).
  terminal16 = {
    # ramiel : peu de teintes, comme le fond. cyan = melange primary / tertiary,
    # magenta = secondary (pas de violet). le rouge est le core.
    ramiel = [
      "#252b29"
      "#e8502a"
      "#85d6c1"
      "#d9c27a"
      "#aacbe4"
      "#b1ccc4"
      "#97d1d3"
      "#bfc9c4"
      "#5d6763"
      "#ee7a5a"
      "#a0f2dd"
      "#e0cd92"
      "#cbe6ff"
      "#cde8e0"
      "#b5e6ea"
      "#dee4e0"
    ];
    # ramiel-orange : meme correspondance de slots que ramiel, sur la palette orange.
    # cyan = melange primary / tertiary, magenta = secondary, rouge = core cramoisi.
    ramiel-orange = [
      "#312822"
      "#ec3b52"
      "#ffb77c"
      "#d9c27a"
      "#c4cb96"
      "#e3c0a6"
      "#e2c189"
      "#d6c3b6"
      "#706257"
      "#f16c7d"
      "#ffdcc2"
      "#e0cd92"
      "#e1e7b1"
      "#ffdcc2"
      "#f0e2ba"
      "#efe0d6"
    ];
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
    copland = [
      "#28200f"
      "#d9442f"
      "#b9c46a"
      "#f0c860"
      "#c89a58"
      "#e0a06a"
      "#d8b25a"
      "#e8c88a"
      "#5c4a22"
      "#e85a3a"
      "#cdd47a"
      "#ffd870"
      "#e0b070"
      "#f0b888"
      "#ecc888"
      "#f7ecca"
    ];
    blood = [
      "#1e1824"
      "#c0667e"
      "#82a08c"
      "#c4a878"
      "#8a7aa6"
      "#bf7593"
      "#6f9a98"
      "#c2b6c0"
      "#4c4450"
      "#d07e96"
      "#9ab4a2"
      "#d4bc90"
      "#a08cc0"
      "#cf90ac"
      "#8ab4b0"
      "#e0d6dc"
    ];
    # herbanium : encre sombre sur velin clair, comme latte. black = encre courante,
    # white = surface2 (presque invisible en texte, d'usage pour les fonds). magenta =
    # prune d'encre, car mauve (bronze) se confondrait avec le jaune ocre. les bright
    # restent assez sombres pour etre lisibles sur le fond.
    herbanium = [
      "#383126"
      "#9b3b2c"
      "#4a6144"
      "#7f5e1c"
      "#455d6b"
      "#7d4c62"
      "#3f6359"
      "#c5ba9f"
      "#5e5443"
      "#a5483a"
      "#566f4f"
      "#8f6a20"
      "#4a6875"
      "#8f5a6e"
      "#466e63"
      "#d3cab3"
    ];

    # lesende : encre sur bleu pale, memes roles que herbanium (white = surface2, pour les
    # fonds). magenta = prune, entre la pivoine et les reflets de la robe.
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
  };

  accent = "mauve"; # le SLOT accent (or en copland, plum-rose en blood)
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
    dynamic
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
