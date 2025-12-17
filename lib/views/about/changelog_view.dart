import 'package:flutter/material.dart';
import '../../main.dart';

class ChangelogView extends StatelessWidget {
  const ChangelogView({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> changelog = [
      {
        'version': '1.0.0',
        'date': '2025-12-16',
        'changes': [
          'Lanzamiento inicial de App621',
          'Navegación de posts con vista de cuadrícula',
          'Búsqueda avanzada con autocompletado de tags',
          'Soporte para favoritos y votos',
          'Vista de perfil de usuario',
          'Descarga de imágenes y videos',
          'Soporte multi-idioma (EN, ES, FR, DE)',
          'Tema claro y oscuro',
          'Menú de navegación con tags, pools, artistas, etc.',
          'Búsquedas guardadas e historial',
          'Configuración de seguridad con PIN y biometría',
          'Lista negra de tags',
        ],
      },
      {
        'version': '0.9.0-beta',
        'date': '2025-12-01',
        'changes': [
          'Versión beta inicial',
          'Funcionalidades básicas de navegación',
          'Sistema de autenticación',
        ],
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('changelog')),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: changelog.length,
        itemBuilder: (context, index) {
          final version = changelog[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'v${version['version']}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        version['date'] as String,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...(version['changes'] as List<String>).map((change) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.add_circle, size: 16, color: Colors.green[600]),
                          const SizedBox(width: 8),
                          Expanded(child: Text(change)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
