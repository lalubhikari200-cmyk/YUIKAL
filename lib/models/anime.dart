/// Which placeholder drawing to show instead of a real poster.
enum ArtStyle { moon, city, rings, waves, eclipse, forest, ship }

class Anime {
  const Anime({required this.title, required this.subtitle, required this.art});

  final String title;
  final String subtitle;
  final ArtStyle art;
}

class EpisodeUpdate {
  const EpisodeUpdate({
    required this.title,
    required this.subtitle,
    required this.art,
    this.isNew = false,
  });

  final String title;
  final String subtitle;
  final ArtStyle art;
  final bool isNew;
}
