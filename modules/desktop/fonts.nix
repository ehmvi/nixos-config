# module: desktop/fonts
# system fonts — jetbrains mono nerd font
{ pkgs, ... }:

{
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    noto-fonts-cjk-sans
    # emoji en couleur, deja tire par les paquets par defaut de nixos : on le dit ici
    noto-fonts-color-emoji
    # police proportionnelle, pour les pages et les documents qui demandent sans-serif
    inter
    # symboles : noto symbols 1 et 2, maths, et les autres ecritures de noto
    noto-fonts
    # icones nerd font seules ("Symbols Nerd Font", repli de wezterm)
    nerd-fonts.symbols-only
    # logo apple (U+F8FF) et glyphes sf symbols, voir pkgs/apple-fonts.nix
    (callPackage ../../pkgs/apple-fonts.nix { })
  ];

  # polices par defaut de fontconfig. l'interface reste en jetbrains mono (gtk, qt,
  # vesktop, obsidian) ; sans-serif ne sert qu'au contenu. serif garde dejavu.
  # les emoji passent apres chaque famille, en couleur.
  fonts.fontconfig.defaultFonts = {
    monospace = [
      "JetBrainsMono Nerd Font"
      "Noto Sans Mono CJK JP"
    ];
    sansSerif = [
      "Inter"
      "Noto Sans CJK JP"
    ];
    emoji = [ "Noto Color Emoji" ];
  };
}
