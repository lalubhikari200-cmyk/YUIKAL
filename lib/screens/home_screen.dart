import 'package:material_ui/material_ui.dart';

import '../data/sample_anime.dart';
import '../theme.dart';
import '../widgets/anime_row.dart';
import '../widgets/home_header.dart';
import '../widgets/section_title.dart';
import '../widgets/trending_banner.dart';
import '../widgets/update_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const sectionGap = SizedBox(height: 18);
    const titleGap = SizedBox(height: 4);

    // SingleChildScrollView keeps every section alive, so the banner page and
    // watchlist button do not reset while scrolling.
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        key: const PageStorageKey('home'),
        padding: const EdgeInsets.only(top: 16, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: HomeHeader(),
            ),
            sectionGap,
            const SectionTitle('Trending Anime'),
            titleGap,
            const TrendingBanner(items: trendingAnime),
            sectionGap,
            const SectionTitle('Ongoing Anime'),
            titleGap,
            const AnimeRow(items: ongoingAnime),
            sectionGap,
            const SectionTitle('Upcoming Anime'),
            titleGap,
            const AnimeRow(items: upcomingAnime, subtitleColor: AppColors.upcoming),
            sectionGap,
            const SectionTitle('Recently Updated'),
            titleGap,
            for (final update in recentUpdates)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: UpdateTile(update),
              ),
          ],
        ),
      ),
    );
  }
}
