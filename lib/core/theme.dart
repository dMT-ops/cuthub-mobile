import 'package:material_ui/material_ui.dart';

/// Identidade visual do CutHub, a mesma do site: fundo quase preto e dourado.
class CutHubCores {
  static const fundo = Color(0xFF0A0A0A);
  static const superficie = Color(0xFF161616);
  static const borda = Color(0xFF2A2A2A);
  static const dourado = Color(0xFFECAC07);
  static const texto = Color(0xFFF5F2EA);
  static const textoSuave = Color(0xFFA8A49A);
  static const erro = Color(0xFFFF6B5E);
}

ThemeData temaCutHub() {
  const esquema = ColorScheme.dark(
    primary: CutHubCores.dourado,
    onPrimary: Colors.black,
    surface: CutHubCores.superficie,
    onSurface: CutHubCores.texto,
    error: CutHubCores.erro,
    onError: Colors.black,
  );

  final borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: CutHubCores.borda),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: CutHubCores.fundo,
    appBarTheme: const AppBarTheme(
      backgroundColor: CutHubCores.fundo,
      foregroundColor: CutHubCores.texto,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CutHubCores.superficie,
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(
        borderSide: const BorderSide(color: CutHubCores.dourado, width: 1.5),
      ),
      labelStyle: const TextStyle(color: CutHubCores.textoSuave),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: CutHubCores.superficie,
      indicatorColor: Color(0x33ECAC07),
    ),
  );
}
