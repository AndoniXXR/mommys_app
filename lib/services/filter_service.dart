import 'package:shared_preferences/shared_preferences.dart';

class FilterService {
  static final FilterService _instance = FilterService._internal();
  factory FilterService() => _instance;
  FilterService._internal();

  // Ratings
  bool showExplicit = true;
  bool showQuestionable = true;
  bool showSafe = true;

  // Type
  // 0: All, 1: Images, 2: Videos, 3: Gifs
  int postType = 0;

  // Sort
  // 0: Newest, 1: Oldest, 2: Score, 3: Favorites
  int sortOrder = 0;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    showExplicit = prefs.getBool('filter_explicit') ?? true;
    showQuestionable = prefs.getBool('filter_questionable') ?? true;
    showSafe = prefs.getBool('filter_safe') ?? true;
    postType = prefs.getInt('filter_type') ?? 0;
    sortOrder = prefs.getInt('filter_sort') ?? 0;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('filter_explicit', showExplicit);
    await prefs.setBool('filter_questionable', showQuestionable);
    await prefs.setBool('filter_safe', showSafe);
    await prefs.setInt('filter_type', postType);
    await prefs.setInt('filter_sort', sortOrder);
  }

  String getFilterString() {
    List<String> parts = [];

    // Ratings
    // If all are checked, no filter needed (usually).
    // If some are unchecked, we exclude them.
    if (!showExplicit) parts.add('-rating:explicit');
    if (!showQuestionable) parts.add('-rating:questionable');
    if (!showSafe) parts.add('-rating:safe');

    // Type
    switch (postType) {
      case 1: // Only Images (No animations)
        parts.add('-type:webm');
        parts.add('-type:gif');
        parts.add('-type:swf');
        break;
      case 2: // Only Videos
        parts.add('type:webm');
        break;
      case 3: // Only Gifs
        parts.add('type:gif');
        break;
    }

    // Sort is handled client-side per user request
    
    return parts.join(' ');
  }
}
