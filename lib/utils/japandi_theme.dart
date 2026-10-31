import 'package:flutter/material.dart';

/// Familias tipográficas unificadas del sistema:
/// - [kFontDisplay] ('Outfit'): Tipografía geométrica estilo Noir Pro / Moon, limpia, armónica y con peso real para títulos.
/// - [kFontBody] ('PlusJakartaSans'): Tipografía moderna de app, amigable y ultra legible para platos, precios y UI.
const String kFontDisplay = 'Outfit';
const String kFontBody = 'PlusJakartaSans';

/// Sistema de Diseño Oficial: "Japandi / Zen Digital" para MenuQR.
/// Combina la calidez artesanal japonesa (wabi-sabi) con la claridad
/// funcional escandinava y contraste accesible WCAG AA/AAA.
class JapandiColors {
  JapandiColors._();

  // Lienzos y superficies principales
  static const Color hinokiPaper = Color(0xFFF7F4EF); // Fondo general cálido
  static const Color ceramicWhite = Color(0xFFFCFBF9); // Tarjetas y modales
  static const Color oatStone = Color(0xFFEFECE6); // Sidebar, chips y celdas Bento

  // Marca y acentos principales
  static const Color deepMoss = Color(0xFF3A4D39); // Primario (botones, precios, activo)
  static const Color deepMossDark = Color(0xFF283627); // Hover / énfasis oscuro

  // Pasteles funcionales Japandi
  static const Color matchaMist = Color(0xFFCFD8CC); // Bienvenida, cafetería, online
  static const Color matchaSoft = Color(0xFFE4EAE2); // Fondo suave matcha
  static const Color sakuraClay = Color(0xFFEBD6CE); // Promos, destacados, avisos suaves
  static const Color sakuraSoft = Color(0xFFF5EAE6); // Fondo suave sakura
  static const Color yuzuCream = Color(0xFFF2E6C9); // Métricas, etiquetas especiales
  static const Color yuzuSoft = Color(0xFFF9F3E3); // Fondo suave yuzu

  // Tipografía y bordes (Accesibilidad WCAG AA/AAA)
  static const Color sumiInk = Color(0xFF262523); // Texto primario (contraste > 11:1)
  static const Color bambooGray = Color(0xFF6E6A63); // Texto secundario (contraste > 4.8:1)
  static const Color mutedStone = Color(0xFF9C968D); // Iconos inactivos / placeholders
  static const Color stoneBorder = Color(0xFFE2DDD5); // Bordes finos arquitectónicos 1px

  // Estados semánticos serenos
  static const Color terracottaError = Color(0xFFB84A39); // Error sobrio
}

/// Paleta cromática y tokens visuales de cada uno de los 4 estilos de Carta Pública
/// seleccionables desde el CRM.
class CartaThemePalette {
  final String id;
  final String nombre;
  final String subtitulo;
  final String descripcionCorta;
  final IconData icono;
  final bool esOscuro;
  final bool esSakura;
  final bool esShibuya;

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final double borderWidth;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color accentPrimary;
  final Color onAccentPrimary;
  final Color accentSecondary;
  final Color onAccentSecondary;
  final Color accentHighlight;
  final Color onAccentHighlight;

  final Color wifiBannerBg;
  final Color wifiBannerBorder;
  final Color wifiBannerText;
  final Color wifiBannerAccent;

  final Color topStripBg;
  final Color topStripText;

  final Color ticketBg;
  final Color ticketHeaderBg;
  final Color ticketHeaderText;

  const CartaThemePalette({
    required this.id,
    required this.nombre,
    required this.subtitulo,
    required this.descripcionCorta,
    required this.icono,
    this.esOscuro = false,
    this.esSakura = false,
    this.esShibuya = false,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    this.borderWidth = 1.0,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentPrimary,
    required this.onAccentPrimary,
    required this.accentSecondary,
    required this.onAccentSecondary,
    required this.accentHighlight,
    required this.onAccentHighlight,
    required this.wifiBannerBg,
    required this.wifiBannerBorder,
    required this.wifiBannerText,
    required this.wifiBannerAccent,
    required this.topStripBg,
    required this.topStripText,
    required this.ticketBg,
    required this.ticketHeaderBg,
    required this.ticketHeaderText,
  });

  /// 1. Versión Estándar: Japandi Zen (Hinoki & Matcha)
  static const CartaThemePalette estandar = CartaThemePalette(
    id: 'estandar',
    nombre: 'Zen Estándar',
    subtitulo: 'Hinoki & Matcha',
    descripcionCorta: 'Papel cálido, cerámica blanca y verde musgo orgánico.',
    icono: Icons.spa_outlined,
    background: Color(0xFFF7F4EF),
    surface: Color(0xFFFCFBF9),
    surfaceAlt: Color(0xFFEFECE6),
    border: Color(0xFFE2DDD5),
    borderWidth: 1.0,
    textPrimary: Color(0xFF262523),
    textSecondary: Color(0xFF6E6A63),
    textMuted: Color(0xFF9C968D),
    accentPrimary: Color(0xFF3A4D39),
    onAccentPrimary: Colors.white,
    accentSecondary: Color(0xFF3A4D39),
    onAccentSecondary: Colors.white,
    accentHighlight: Color(0xFFF2E6C9),
    onAccentHighlight: Color(0xFF262523),
    wifiBannerBg: Color(0xFFE4EAE2),
    wifiBannerBorder: Color(0xFFCFD8CC),
    wifiBannerText: Color(0xFF262523),
    wifiBannerAccent: Color(0xFF3A4D39),
    topStripBg: Color(0xFFEFECE6),
    topStripText: Color(0xFF3A4D39),
    ticketBg: Color(0xFFFCFBF9),
    ticketHeaderBg: Color(0xFFEFECE6),
    ticketHeaderText: Color(0xFF262523),
  );

  /// 2. Japandi Noir: Sumi & Espresso Dark (Modo Oscuro Cálido y Relajante)
  static const CartaThemePalette noir = CartaThemePalette(
    id: 'noir',
    nombre: 'Japandi Noir',
    subtitulo: 'Sumi & Espresso Dark',
    descripcionCorta: 'Oscuro ambiental, nogal tostado y acentos ámbar dorado.',
    icono: Icons.nights_stay_outlined,
    esOscuro: true,
    background: Color(0xFF161412),
    surface: Color(0xFF221F1B),
    surfaceAlt: Color(0xFF2C2722),
    border: Color(0xFF3A332C),
    borderWidth: 1.0,
    textPrimary: Color(0xFFF5EFE6),
    textSecondary: Color(0xFFB5ACA0),
    textMuted: Color(0xFF82796E),
    accentPrimary: Color(0xFFD4A359),
    onAccentPrimary: Color(0xFF181512),
    accentSecondary: Color(0xFF7A9A82),
    onAccentSecondary: Color(0xFF161412),
    accentHighlight: Color(0xFFD4A359),
    onAccentHighlight: Color(0xFF181512),
    wifiBannerBg: Color(0xFF253027),
    wifiBannerBorder: Color(0xFF425646),
    wifiBannerText: Color(0xFFF5EFE6),
    wifiBannerAccent: Color(0xFFD4A359),
    topStripBg: Color(0xFF1E1B17),
    topStripText: Color(0xFFD4A359),
    ticketBg: Color(0xFF221F1B),
    ticketHeaderBg: Color(0xFF2C2722),
    ticketHeaderText: Color(0xFFD4A359),
  );

  /// 3. Japandi Sakura: Pastel Rosado & Rose Clay (Femenino, Romántico y Serio)
  static const CartaThemePalette sakura = CartaThemePalette(
    id: 'sakura',
    nombre: 'Sakura Pastel',
    subtitulo: 'Rose Clay & Porcelana',
    descripcionCorta: 'Tintes rosados empolvados, delicado, romántico y serio.',
    icono: Icons.local_florist_outlined,
    esSakura: true,
    background: Color(0xFFFDF6F6),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF9EBEB),
    border: Color(0xFFEBCFD2),
    borderWidth: 1.0,
    textPrimary: Color(0xFF362023),
    textSecondary: Color(0xFF7D6165),
    textMuted: Color(0xFFA8898E),
    accentPrimary: Color(0xFFB86570),
    onAccentPrimary: Colors.white,
    accentSecondary: Color(0xFF7C9480),
    onAccentSecondary: Colors.white,
    accentHighlight: Color(0xFFF4D7DA),
    onAccentHighlight: Color(0xFF362023),
    wifiBannerBg: Color(0xFFF7E2E4),
    wifiBannerBorder: Color(0xFFE5BEC3),
    wifiBannerText: Color(0xFF362023),
    wifiBannerAccent: Color(0xFF9E4E59),
    topStripBg: Color(0xFFF9EBEB),
    topStripText: Color(0xFF9E4E59),
    ticketBg: Color(0xFFF9EBEB),
    ticketHeaderBg: Color(0xFFF2D6D9),
    ticketHeaderText: Color(0xFF362023),
  );

  /// 4. Japandi Pop: Shibuya Bauhaus (Disruptivo y Juguetón en Color)
  static const CartaThemePalette shibuya = CartaThemePalette(
    id: 'shibuya',
    nombre: 'Shibuya Bauhaus',
    subtitulo: 'Pop & Color Blocks',
    descripcionCorta: 'Orden Japandi con bloques bermellón, cobalto y amarillo yuzu.',
    icono: Icons.palette_outlined,
    esShibuya: true,
    background: Color(0xFFF6F2E9),
    surface: Color(0xFFFFFDF9),
    surfaceAlt: Color(0xFFEDE6D6),
    border: Color(0xFF22201E),
    borderWidth: 1.4,
    textPrimary: Color(0xFF1E1E1C),
    textSecondary: Color(0xFF57534C),
    textMuted: Color(0xFF878176),
    accentPrimary: Color(0xFFE04F33), // Rojo Bermellón
    onAccentPrimary: Colors.white,
    accentSecondary: Color(0xFF2B50AA), // Azul Cobalto
    onAccentSecondary: Colors.white,
    accentHighlight: Color(0xFFF0B823), // Amarillo Yuzu
    onAccentHighlight: Color(0xFF1E1E1C),
    wifiBannerBg: Color(0xFFFFFDF9),
    wifiBannerBorder: Color(0xFF22201E),
    wifiBannerText: Color(0xFF1E1E1C),
    wifiBannerAccent: Color(0xFF2B50AA),
    topStripBg: Color(0xFF2B50AA),
    topStripText: Colors.white,
    ticketBg: Color(0xFFFFFDF9),
    ticketHeaderBg: Color(0xFFF0B823),
    ticketHeaderText: Color(0xFF1E1E1C),
  );

  static const List<CartaThemePalette> todos = [
    estandar,
    noir,
    sakura,
    shibuya,
  ];

  static CartaThemePalette fromId(String? id) {
    switch (id) {
      case 'noir':
        return noir;
      case 'sakura':
        return sakura;
      case 'shibuya':
        return shibuya;
      case 'estandar':
      default:
        return estandar;
    }
  }
}

class JapandiTheme {
  JapandiTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: JapandiColors.deepMoss,
      brightness: Brightness.light,
      primary: JapandiColors.deepMoss,
      onPrimary: Colors.white,
      primaryContainer: JapandiColors.matchaMist,
      onPrimaryContainer: JapandiColors.sumiInk,
      secondary: JapandiColors.sakuraClay,
      onSecondary: JapandiColors.sumiInk,
      secondaryContainer: JapandiColors.sakuraSoft,
      onSecondaryContainer: JapandiColors.sumiInk,
      tertiary: JapandiColors.yuzuCream,
      surface: JapandiColors.ceramicWhite,
      onSurface: JapandiColors.sumiInk,
      onSurfaceVariant: JapandiColors.bambooGray,
      outline: JapandiColors.stoneBorder,
      error: JapandiColors.terracottaError,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: kFontBody,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: JapandiColors.hinokiPaper,
      splashFactory: InkSparkle.splashFactory,

      // AppBar limpia y serena
      appBarTheme: const AppBarTheme(
        backgroundColor: JapandiColors.hinokiPaper,
        foregroundColor: JapandiColors.sumiInk,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: kFontDisplay,
          color: JapandiColors.sumiInk,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: JapandiColors.sumiInk),
      ),

      // Tarjetas cerámicas con borde fino de piedra
      cardTheme: CardThemeData(
        color: JapandiColors.ceramicWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: JapandiColors.stoneBorder, width: 1),
        ),
      ),

      // Campos de formulario accesibles
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: JapandiColors.ceramicWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(
          fontFamily: kFontBody,
          color: JapandiColors.bambooGray,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          fontFamily: kFontBody,
          color: JapandiColors.mutedStone,
          fontSize: 14,
        ),
        prefixIconColor: JapandiColors.bambooGray,
        suffixIconColor: JapandiColors.bambooGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: JapandiColors.stoneBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: JapandiColors.stoneBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: JapandiColors.deepMoss, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: JapandiColors.terracottaError),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: JapandiColors.terracottaError, width: 1.8),
        ),
      ),

      // Botones principales en Verde Musgo Profundo
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: JapandiColors.deepMoss,
          foregroundColor: Colors.white,
          disabledBackgroundColor: JapandiColors.oatStone,
          disabledForegroundColor: JapandiColors.mutedStone,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: kFontBody,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),

      // Botones secundarios con borde piedra/musgo
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: JapandiColors.deepMoss,
          side: const BorderSide(color: JapandiColors.stoneBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: kFontBody,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: JapandiColors.deepMoss,
          textStyle: const TextStyle(
            fontFamily: kFontBody,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),

      // Chips y filtros pasteles
      chipTheme: ChipThemeData(
        backgroundColor: JapandiColors.oatStone,
        selectedColor: JapandiColors.deepMoss,
        disabledColor: JapandiColors.oatStone,
        side: const BorderSide(color: JapandiColors.stoneBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        labelStyle: const TextStyle(
          fontFamily: kFontBody,
          color: JapandiColors.sumiInk,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: kFontBody,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Diálogos y Bottom Sheets suaves
      dialogTheme: DialogThemeData(
        backgroundColor: JapandiColors.ceramicWhite,
        elevation: 4,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: JapandiColors.stoneBorder),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: kFontDisplay,
          color: JapandiColors.sumiInk,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: JapandiColors.ceramicWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: JapandiColors.sumiInk,
        contentTextStyle: const TextStyle(
          fontFamily: kFontBody,
          color: JapandiColors.hinokiPaper,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: JapandiColors.stoneBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
