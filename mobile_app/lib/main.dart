// Punto de entrada de la aplicación Flutter Kinetik Agent.
// Inicializa los bindings de Flutter, arranca el puente nativo FFI hacia Rust,
// configura GoRouter con las 4 pantallas y aplica el tema Claro/Oscuro reactivo.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'providers/app_providers.dart';
import 'screens/agent_chat_screen.dart';
import 'screens/api_vault_screen.dart';
import 'screens/main_shell.dart';
import 'screens/sessions_screen.dart';
import 'screens/settings_screen.dart';
import 'services/rust_agent_bridge.dart';
import 'theme/app_theme.dart';

final GoRouter _router = GoRouter(
  initialLocation: '/chat',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/chat',
              builder: (context, state) => const AgentChatScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/sessions',
              builder: (context, state) => const SessionsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/vault',
              builder: (context, state) => const ApiVaultScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  await RustAgentBridge.ensureInitialized();

  runApp(
    const ProviderScope(
      child: KinetikAgentApp(),
    ),
  );
}

class KinetikAgentApp extends ConsumerWidget {
  const KinetikAgentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'Kinetik Agent',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: AppTheme.buildTheme(Brightness.light, settings.accentPalette),
      darkTheme: AppTheme.buildTheme(Brightness.dark, settings.accentPalette),
      builder: (context, child) {
        // Puente temporal para paquetes pub que aún usan flutter/material.dart (flutter_markdown_plus)
        // ignore: deprecated_member_use
        return MaterialUiCompatibilityBridge(
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: _router,
    );
  }
}
