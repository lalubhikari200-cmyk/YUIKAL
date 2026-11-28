import '../models/anime.dart';

// Made-up sample data. Real data will replace this in a later phase.

const trendingAnime = [
  Anime(title: 'Moonlit Blade', subtitle: '#1 Trending · Action · ★ 8.7', art: ArtStyle.moon),
  Anime(title: 'Neon Ronin', subtitle: '#2 Trending · Sci-Fi · ★ 8.4', art: ArtStyle.city),
  Anime(title: 'Star Weaver', subtitle: '#3 Trending · Fantasy · ★ 8.2', art: ArtStyle.rings),
];

const ongoingAnime = [
  Anime(title: 'Neon Ronin', subtitle: 'Ep 8 · Fridays', art: ArtStyle.city),
  Anime(title: 'Star Weaver', subtitle: 'Ep 5 · Sundays', art: ArtStyle.rings),
  Anime(title: 'Tide Keeper', subtitle: 'Ep 11 · Mondays', art: ArtStyle.waves),
];

const upcomingAnime = [
  Anime(title: 'Eclipse Order', subtitle: 'Jan 2027', art: ArtStyle.eclipse),
  Anime(title: 'Kodama Road', subtitle: 'Spring 2027', art: ArtStyle.forest),
  Anime(title: 'Sky Courier', subtitle: 'Summer 2027', art: ArtStyle.ship),
];

const recentUpdates = [
  EpisodeUpdate(title: 'Neon Ronin', subtitle: 'Episode 8 · 2 hours ago', art: ArtStyle.city, isNew: true),
  EpisodeUpdate(title: 'Star Weaver', subtitle: 'Episode 5 · Yesterday', art: ArtStyle.rings, isNew: true),
  EpisodeUpdate(title: 'Tide Keeper', subtitle: 'Episode 11 · 3 days ago', art: ArtStyle.waves),
];
