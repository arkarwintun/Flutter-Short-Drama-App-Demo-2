enum MediaType { hls, mp4 }

class RenditionInfo {
  const RenditionInfo({
    required this.name,
    required this.bandwidthBps,
    required this.resolution,
  });

  final String name;
  final int bandwidthBps;
  final String resolution;

  factory RenditionInfo.fromJson(Map<String, dynamic> json) {
    return RenditionInfo(
      name: json['name'] as String,
      bandwidthBps: json['bandwidthBps'] as int,
      resolution: json['resolution'] as String,
    );
  }
}

class Episode {
  const Episode({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.durationLabel,
    required this.isFree,
    required this.mediaType,
    required this.mediaUrl,
    required this.posterUrl,
    this.priceCents = 0,
    this.currency = 'USD',
    this.isNetworkTestTarget = false,
    this.renditions = const [],
  });

  final String id;
  final int number;
  final String title;
  final String description;
  final String durationLabel;
  final bool isFree;
  final MediaType mediaType;
  final String mediaUrl;
  final String posterUrl;
  final int priceCents;
  final String currency;
  final bool isNetworkTestTarget;
  final List<RenditionInfo> renditions;

  bool get isTrailer => id == 'trailer';

  String get displayLabel => isTrailer ? 'Trailer' : 'Episode $number';

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: json['id'] as String,
      number: (json['number'] as num?)?.toInt() ?? 0,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      durationLabel: json['durationLabel'] as String? ?? '',
      isFree: json['isFree'] as bool? ?? false,
      mediaType: (json['mediaType'] as String?) == 'hls'
          ? MediaType.hls
          : MediaType.mp4,
      mediaUrl: json['mediaUrl'] as String,
      posterUrl: json['posterUrl'] as String? ?? '',
      priceCents: (json['priceCents'] as num?)?.toInt() ?? 0,
      currency: json['currency'] as String? ?? 'USD',
      isNetworkTestTarget: json['isNetworkTestTarget'] as bool? ?? false,
      renditions: (json['renditions'] as List<dynamic>? ?? const [])
          .map((item) => RenditionInfo.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SeriesCatalog {
  const SeriesCatalog({
    required this.id,
    required this.title,
    required this.tagline,
    required this.synopsis,
    required this.genre,
    required this.posterUrl,
    required this.backdropUrl,
    required this.trailer,
    required this.episodes,
  });

  final String id;
  final String title;
  final String tagline;
  final String synopsis;
  final String genre;
  final String posterUrl;
  final String backdropUrl;
  final Episode trailer;
  final List<Episode> episodes;

  List<Episode> get playlist => [trailer, ...episodes];

  Episode? byId(String id) {
    for (final item in playlist) {
      if (item.id == id) return item;
    }
    return null;
  }

  Episode? nextAfter(String id) {
    final index = playlist.indexWhere((item) => item.id == id);
    if (index < 0 || index >= playlist.length - 1) return null;
    return playlist[index + 1];
  }

  factory SeriesCatalog.fromJson(Map<String, dynamic> root) {
    final json = root['series'] as Map<String, dynamic>;
    return SeriesCatalog(
      id: json['id'] as String,
      title: json['title'] as String,
      tagline: json['tagline'] as String? ?? '',
      synopsis: json['synopsis'] as String? ?? '',
      genre: json['genre'] as String? ?? '',
      posterUrl: json['posterUrl'] as String? ?? '',
      backdropUrl: json['backdropUrl'] as String? ?? '',
      trailer: Episode.fromJson({
        ...(json['trailer'] as Map<String, dynamic>),
        'number': 0,
      }),
      episodes: (json['episodes'] as List<dynamic>)
          .map((item) => Episode.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
