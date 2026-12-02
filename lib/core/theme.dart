import 'package:material_ui/material_ui.dart';

/// Tema escolhido pelo usuário no botão de sol/lua. Começa escuro.
final modoClaro = ValueNotifier<bool>(false);

/// Identidade visual do CutHub, a mesma do site.
///
/// Dourado e erro são iguais nos dois temas. As cores de superfície e texto
/// acompanham o tema escolhido; a casca do app recria as telas ao trocar
/// (veja `main.dart`), então todo widget lê a cor certa no próximo build.
class CutHubCores {
  static const dourado = Color(0xFFECAC07);
  static const erro = Color(0xFFE5484D);

  /// Faixa de abertura: como a `brand-ink` do site, não segue o tema.
  static const tinta = Color(0xFF0D0D0D);
  static const textoNaTinta = Color(0xFFF5F2EA);
  static const textoSuaveNaTinta = Color(0xFFA8A49A);

  static bool get _claro => modoClaro.value;

  static Color get fundo => _claro ? const Color(0xFFFAF8F4) : const Color(0xFF0A0A0A);
  static Color get superficie => _claro ? const Color(0xFFFFFFFF) : const Color(0xFF161616);
  static Color get borda => _claro ? const Color(0xFFE7E2D8) : const Color(0xFF2A2A2A);
  static Color get texto => _claro ? const Color(0xFF1A1917) : const Color(0xFFF5F2EA);
  static Color get textoSuave => _claro ? const Color(0xFF6E695F) : const Color(0xFFA8A49A);
}

ThemeData temaCutHub() {
  final claro = modoClaro.value;
  final esquema = (claro ? const ColorScheme.light() : const ColorScheme.dark()).copyWith(
    primary: CutHubCores.dourado,
    onPrimary: Colors.black,
    surface: CutHubCores.superficie,
    onSurface: CutHubCores.texto,
    error: CutHubCores.erro,
    onError: Colors.white,
  );

  final borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: CutHubCores.borda),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: claro ? Brightness.light : Brightness.dark,
    colorScheme: esquema,
    scaffoldBackgroundColor: CutHubCores.fundo,
    appBarTheme: AppBarTheme(
      backgroundColor: CutHubCores.fundo,
      foregroundColor: CutHubCores.texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: CutHubCores.borda)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CutHubCores.superficie,
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(
        borderSide: const BorderSide(color: CutHubCores.dourado, width: 1.5),
      ),
      labelStyle: TextStyle(color: CutHubCores.textoSuave),
      hintStyle: TextStyle(color: CutHubCores.textoSuave),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: CutHubCores.texto,
        side: BorderSide(color: CutHubCores.borda),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: CutHubCores.superficie,
      indicatorColor: CutHubCores.dourado.withValues(alpha: 0.2),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? CutHubCores.texto : CutHubCores.textoSuave,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? CutHubCores.dourado : CutHubCores.textoSuave,
        ),
      ),
    ),
    dividerColor: CutHubCores.borda,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
