/// ===========================================================================
/// POST MODEL - Data Models for e621/e926 Posts
/// ===========================================================================
/// 
/// This file contains all the data models used to represent posts from the
/// e621/e926 API. The main Post class contains nested classes for:
/// 
/// - PostScore: Vote counts (up, down, total)
/// - PostFile: Original file info (URL, dimensions, size, extension)
/// - PostPreview: Thumbnail image info
/// - PostSample: Sample/preview image for larger posts
/// - PostTags: Tag categories (artist, character, copyright, species, etc.)
/// - PostRelationships: Parent/child post relationships
/// 
/// All models include fromJson() and toJson() methods for serialization.
/// ===========================================================================

/// Represents a single post from the e621/e926 API
class Post {
  /// Unique post identifier
  final int id;
  
  /// Post description/notes (may contain DText formatting)
  final String? description;
  
  /// Content rating: 's' (safe), 'q' (questionable), 'e' (explicit)
  final String rating;
  
  /// Number of users who favorited this post
  final int favCount;
  
  /// Vote score information
  final PostScore score;
  
  /// Original file information
  final PostFile file;
  
  /// Thumbnail preview information
  final PostPreview preview;
  
  /// Sample image for large files
  final PostSample sample;
  
  /// All tags organized by category
  final PostTags tags;
  
  /// Source URLs for the content
  final List<String> sources;
  
  /// Whether the current user has favorited this post
  final bool isFavorited;
  
  /// Parent/child post relationships
  final PostRelationships relationships;
  
  /// List of pool IDs this post belongs to
  final List<int> pools;

  Post({
    required this.id,
    this.description,
    required this.rating,
    required this.favCount,
    required this.score,
    required this.file,
    required this.preview,
    required this.sample,
    required this.tags,
    required this.sources,
    required this.isFavorited,
    required this.relationships,
    required this.pools,
  });

  /// Create a Post from JSON API response
  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'],
      description: json['description'],
      rating: json['rating'],
      favCount: json['fav_count'],
      score: PostScore.fromJson(json['score']),
      file: PostFile.fromJson(json['file']),
      preview: PostPreview.fromJson(json['preview']),
      sample: PostSample.fromJson(json['sample']),
      tags: PostTags.fromJson(json['tags']),
      sources: List<String>.from(json['sources']),
      isFavorited: json['is_favorited'],
      relationships: PostRelationships.fromJson(json['relationships'] ?? {}),
      pools: List<int>.from(json['pools'] ?? []),
    );
  }

  /// Convert Post to JSON for storage/transmission
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'description': description,
      'rating': rating,
      'fav_count': favCount,
      'score': score.toJson(),
      'file': file.toJson(),
      'preview': preview.toJson(),
      'sample': sample.toJson(),
      'tags': tags.toJson(),
      'sources': sources,
      'is_favorited': isFavorited,
      'relationships': relationships.toJson(),
      'pools': pools,
    };
  }
}

/// Vote score information for a post
class PostScore {
  /// Number of upvotes
  final int up;
  
  /// Number of downvotes
  final int down;
  
  /// Net score (up - down)
  final int total;

  PostScore({
    required this.up,
    required this.down,
    required this.total,
  });

  factory PostScore.fromJson(Map<String, dynamic> json) {
    return PostScore(
      up: json['up'],
      down: json['down'],
      total: json['total'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'up': up,
      'down': down,
      'total': total,
    };
  }
}

class PostFile {
  final String? url;
  final int width;
  final int height;
  final String ext;

  PostFile({
    this.url,
    required this.width,
    required this.height,
    required this.ext,
  });

  factory PostFile.fromJson(Map<String, dynamic> json) {
    return PostFile(
      url: json['url'],
      width: json['width'],
      height: json['height'],
      ext: json['ext'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'width': width,
      'height': height,
      'ext': ext,
    };
  }
}

class PostPreview {
  final String? url;
  final int width;
  final int height;

  PostPreview({
    this.url,
    required this.width,
    required this.height,
  });

  factory PostPreview.fromJson(Map<String, dynamic> json) {
    return PostPreview(
      url: json['url'],
      width: json['width'],
      height: json['height'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'width': width,
      'height': height,
    };
  }
}

class PostSample {
  final bool has;
  final int height;
  final int width;
  final String? url;
  final PostAlternates? alternates;

  PostSample({
    required this.has,
    required this.height,
    required this.width,
    this.url,
    this.alternates,
  });

  factory PostSample.fromJson(Map<String, dynamic> json) {
    return PostSample(
      has: json['has'],
      height: json['height'],
      width: json['width'],
      url: json['url'],
      alternates: json['alternates'] != null
          ? PostAlternates.fromJson(json['alternates'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'has': has,
      'height': height,
      'width': width,
      'url': url,
      'alternates': alternates?.toJson(),
    };
  }
}

class PostAlternates {
  final PostAlternate? original;

  PostAlternates({this.original});

  factory PostAlternates.fromJson(Map<String, dynamic> json) {
    return PostAlternates(
      original: json['original'] != null
          ? PostAlternate.fromJson(json['original'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'original': original?.toJson(),
    };
  }
}

class PostAlternate {
  final String? type;
  final int? height;
  final int? width;
  final String? url;

  PostAlternate({
    this.type,
    this.height,
    this.width,
    this.url,
  });

  factory PostAlternate.fromJson(Map<String, dynamic> json) {
    return PostAlternate(
      type: json['type'],
      height: json['height'],
      width: json['width'],
      url: json['url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'height': height,
      'width': width,
      'url': url,
    };
  }
}

class PostTags {
  final List<String> general;
  final List<String> species;
  final List<String> character;
  final List<String> copyright;
  final List<String> artist;
  final List<String> invalid;
  final List<String> lore;
  final List<String> meta;

  PostTags({
    required this.general,
    required this.species,
    required this.character,
    required this.copyright,
    required this.artist,
    required this.invalid,
    required this.lore,
    required this.meta,
  });

  factory PostTags.fromJson(Map<String, dynamic> json) {
    return PostTags(
      general: List<String>.from(json['general']),
      species: List<String>.from(json['species']),
      character: List<String>.from(json['character']),
      copyright: List<String>.from(json['copyright']),
      artist: List<String>.from(json['artist']),
      invalid: List<String>.from(json['invalid']),
      lore: List<String>.from(json['lore']),
      meta: List<String>.from(json['meta']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'general': general,
      'species': species,
      'character': character,
      'copyright': copyright,
      'artist': artist,
      'invalid': invalid,
      'lore': lore,
      'meta': meta,
    };
  }
}

class PostRelationships {
  final int? parentId;
  final bool hasChildren;
  final bool hasActiveChildren;
  final List<int> children;

  PostRelationships({
    this.parentId,
    required this.hasChildren,
    required this.hasActiveChildren,
    required this.children,
  });

  factory PostRelationships.fromJson(Map<String, dynamic> json) {
    return PostRelationships(
      parentId: json['parent_id'],
      hasChildren: json['has_children'] ?? false,
      hasActiveChildren: json['has_active_children'] ?? false,
      children: List<int>.from(json['children'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'parent_id': parentId,
      'has_children': hasChildren,
      'has_active_children': hasActiveChildren,
      'children': children,
    };
  }
}
