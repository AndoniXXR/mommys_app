import 'package:flutter/material.dart';
import '../../main.dart';

class NewsView extends StatelessWidget {
  const NewsView({super.key});

  @override
  Widget build(BuildContext context) {
    // Lista de noticias de la app (hardcoded por ahora, se puede conectar a un backend)
    final List<Map<String, dynamic>> news = [
      {
        'title': 'App621 v1.0.0 Lanzamiento',
        'date': '2025-12-16',
        'content': '¡Bienvenido a App621! La primera versión oficial de la aplicación ya está disponible. Incluye navegación de posts, búsqueda avanzada, favoritos, y mucho más.',
        'icon': Icons.celebration,
      },
      {
        'title': 'Nuevas funciones de navegación',
        'date': '2025-12-15',
        'content': 'Ahora puedes navegar por tags, pools, artistas, comentarios, sets, wiki, blips y usuarios desde el menú de navegación.',
        'icon': Icons.explore,
      },
      {
        'title': 'Soporte multi-idioma',
        'date': '2025-12-14',
        'content': 'La aplicación ahora está disponible en inglés, español, francés y alemán. ¡Ayúdanos a traducir a más idiomas!',
        'icon': Icons.language,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('news')),
      ),
      body: news.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.newspaper, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    languageProvider.translate('no_news'),
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: news.length,
              itemBuilder: (context, index) {
                final item = news[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(item['icon'] as IconData, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item['title'] as String,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['date'] as String,
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        Text(item['content'] as String),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
