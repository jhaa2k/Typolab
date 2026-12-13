// Generated from the checksum-pinned families in tool/font_catalog.json.
class StudioFont {
  const StudioFont(
    this.family,
    this.category, {
    this.licenseFile,
    this.sample,
    this.variable = false,
    this.title,
  });
  final String family;
  final String category;
  final String? licenseFile;
  final String? sample;
  final bool variable;
  final String? title;
  String get label => title ?? family;
}

const studioFontCategories = [
  'All',
  'Sans',
  'Serif',
  'Display',
  'Script',
  'Mono',
  'More scripts',
  'System',
  'Imported',
];

const _systemFonts = [
  StudioFont('sans-serif', 'System'),
  StudioFont('serif', 'System'),
  StudioFont('monospace', 'System'),
];

const bundledStudioFonts = [
  StudioFont('Poppins', 'Sans', licenseFile: 'assets/fonts/poppins/OFL.txt'),
  StudioFont(
    'Inter',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/inter-OFL.txt',
  ),
  StudioFont(
    'Manrope',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/manrope-OFL.txt',
  ),
  StudioFont(
    'DM Sans',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/dmsans-OFL.txt',
  ),
  StudioFont(
    'Nunito',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/nunito-OFL.txt',
  ),
  StudioFont(
    'Montserrat',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/montserrat-OFL.txt',
  ),
  StudioFont(
    'Outfit',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/outfit-OFL.txt',
  ),
  StudioFont(
    'Plus Jakarta Sans',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/plusjakartasans-OFL.txt',
  ),
  StudioFont(
    'Rubik',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/rubik-OFL.txt',
  ),
  StudioFont(
    'Work Sans',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/worksans-OFL.txt',
  ),
  StudioFont(
    'Sora',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/sora-OFL.txt',
  ),
  StudioFont(
    'Lexend',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/lexend-OFL.txt',
  ),
  StudioFont(
    'Figtree',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/figtree-OFL.txt',
  ),
  StudioFont(
    'Quicksand',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/quicksand-OFL.txt',
  ),
  StudioFont(
    'Barlow',
    'Sans',
    licenseFile: 'assets/fonts/library/licenses/barlow-OFL.txt',
  ),
  StudioFont(
    'Jost',
    'Sans',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/jost-OFL.txt',
  ),
  StudioFont(
    'Fraunces',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/fraunces-OFL.txt',
  ),
  StudioFont(
    'Playfair Display',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/playfairdisplay-OFL.txt',
  ),
  StudioFont(
    'DM Serif Display',
    'Serif',
    licenseFile: 'assets/fonts/library/licenses/dmserifdisplay-OFL.txt',
  ),
  StudioFont(
    'Cormorant Garamond',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/cormorantgaramond-OFL.txt',
  ),
  StudioFont(
    'Libre Baskerville',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/librebaskerville-OFL.txt',
  ),
  StudioFont(
    'Bitter',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/bitter-OFL.txt',
  ),
  StudioFont(
    'Lora',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/lora-OFL.txt',
  ),
  StudioFont(
    'Crimson Pro',
    'Serif',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/crimsonpro-OFL.txt',
  ),
  StudioFont(
    'Prata',
    'Serif',
    licenseFile: 'assets/fonts/library/licenses/prata-OFL.txt',
  ),
  StudioFont(
    'Bebas Neue',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/bebasneue-OFL.txt',
  ),
  StudioFont(
    'Anton',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/anton-OFL.txt',
  ),
  StudioFont(
    'Oswald',
    'Display',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/oswald-OFL.txt',
  ),
  StudioFont(
    'Space Grotesk',
    'Display',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/spacegrotesk-OFL.txt',
  ),
  StudioFont(
    'Archivo Black',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/archivoblack-OFL.txt',
  ),
  StudioFont(
    'Bungee',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/bungee-OFL.txt',
  ),
  StudioFont(
    'Lilita One',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/lilitaone-OFL.txt',
  ),
  StudioFont(
    'Righteous',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/righteous-OFL.txt',
  ),
  StudioFont(
    'Black Ops One',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/blackopsone-OFL.txt',
  ),
  StudioFont(
    'Abril Fatface',
    'Display',
    licenseFile: 'assets/fonts/library/licenses/abrilfatface-OFL.txt',
  ),
  StudioFont(
    'Cinzel',
    'Display',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/cinzel-OFL.txt',
  ),
  StudioFont(
    'Unbounded',
    'Display',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/unbounded-OFL.txt',
  ),
  StudioFont(
    'Caveat',
    'Script',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/caveat-OFL.txt',
  ),
  StudioFont(
    'Pacifico',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/pacifico-OFL.txt',
  ),
  StudioFont(
    'Dancing Script',
    'Script',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/dancingscript-OFL.txt',
  ),
  StudioFont(
    'Great Vibes',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/greatvibes-OFL.txt',
  ),
  StudioFont(
    'Sacramento',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/sacramento-OFL.txt',
  ),
  StudioFont(
    'Kaushan Script',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/kaushanscript-OFL.txt',
  ),
  StudioFont(
    'Kalam',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/kalam-OFL.txt',
  ),
  StudioFont(
    'Caveat Brush',
    'Script',
    licenseFile: 'assets/fonts/library/licenses/caveatbrush-OFL.txt',
  ),
  StudioFont(
    'JetBrains Mono',
    'Mono',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/jetbrainsmono-OFL.txt',
  ),
  StudioFont(
    'Space Mono',
    'Mono',
    licenseFile: 'assets/fonts/library/licenses/spacemono-OFL.txt',
  ),
  StudioFont(
    'IBM Plex Mono',
    'Mono',
    licenseFile: 'assets/fonts/library/licenses/ibmplexmono-OFL.txt',
  ),
  StudioFont(
    'Fira Code',
    'Mono',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/firacode-OFL.txt',
  ),
  StudioFont(
    'Inconsolata',
    'Mono',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/inconsolata-OFL.txt',
  ),
  StudioFont(
    'Roboto Mono',
    'Mono',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/robotomono-OFL.txt',
  ),
  StudioFont(
    'DM Mono',
    'Mono',
    licenseFile: 'assets/fonts/library/licenses/dmmono-OFL.txt',
  ),
  StudioFont(
    'Hind',
    'More scripts',
    sample: 'डिज़ाइन की नई भाषा',
    licenseFile: 'assets/fonts/library/licenses/hind-OFL.txt',
  ),
  StudioFont(
    'Mukta',
    'More scripts',
    sample: 'अक्षरों की दुनिया',
    licenseFile: 'assets/fonts/library/licenses/mukta-OFL.txt',
  ),
  StudioFont(
    'Tiro Devanagari Hindi',
    'More scripts',
    sample: 'सृजन की नई दिशा',
    licenseFile: 'assets/fonts/library/licenses/tirodevanagarihindi-OFL.txt',
  ),
  StudioFont(
    'Noto Sans Oriya',
    'More scripts',
    sample: 'ସୃଜନ ଓ ଡିଜାଇନ୍',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/notosansoriya-OFL.txt',
  ),
  StudioFont(
    'Tajawal',
    'More scripts',
    sample: 'فن الحروف',
    licenseFile: 'assets/fonts/library/licenses/tajawal-OFL.txt',
  ),
  StudioFont(
    'Cairo',
    'More scripts',
    sample: 'تصميم الحروف',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/cairo-OFL.txt',
  ),
  StudioFont(
    'Noto Sans Thai',
    'More scripts',
    sample: 'อักษรและการออกแบบ',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/notosansthai-OFL.txt',
  ),
  StudioFont(
    'Noto Sans Bengali',
    'More scripts',
    sample: 'অক্ষরের নকশা',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/notosansbengali-OFL.txt',
  ),
  StudioFont(
    'Noto Sans Tamil',
    'More scripts',
    sample: 'எழுத்து வடிவமைப்பு',
    variable: true,
    licenseFile: 'assets/fonts/library/licenses/notosanstamil-OFL.txt',
  ),
];

final studioVariableWeightFamilies = Set<String>.unmodifiable(
  bundledStudioFonts.where((font) => font.variable).map((font) => font.family),
);

String studioFontTitle(String family) {
  return family.replaceFirst(
    RegExp(r'_(?:ttf|otf)?_?l[0-9]+_[0-9]+$', caseSensitive: false),
    '',
  );
}

List<StudioFont> visibleStudioFonts({
  String category = 'All',
  String query = '',
  Iterable<String> imported = const [],
}) {
  final terms = query.toLowerCase().trim().split(RegExp(r'\s+'));
  final options = <StudioFont>[
    bundledStudioFonts.first,
    ..._systemFonts,
    ...bundledStudioFonts.skip(1),
    for (final family in imported)
      StudioFont(family, 'Imported', title: studioFontTitle(family)),
  ];
  return options
      .where((font) {
        if (category != 'All' && category != font.category) return false;
        final search =
            '${font.label} ${font.category} ${font.variable ? "variable" : ""}'
                .toLowerCase();
        return terms.every(search.contains);
      })
      .toList(growable: false);
}
