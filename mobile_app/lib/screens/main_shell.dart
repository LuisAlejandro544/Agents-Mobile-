// Contenedor principal de navegación móvil con barra inferior ergonómica (NavigationBar).
// Coordina las cuatro pantallas independientes (Agente, Sesiones, Bóveda API y Ajustes)
// manteniendo el estado vivo de cada pestaña mediante StatefulNavigationShell.

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.bot),
            selectedIcon: Icon(LucideIcons.bot),
            label: 'Agente',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.messageSquare),
            selectedIcon: Icon(LucideIcons.messageSquare),
            label: 'Sesiones',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.keyRound),
            selectedIcon: Icon(LucideIcons.keyRound),
            label: 'Bóveda API',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.settings),
            selectedIcon: Icon(LucideIcons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
