import 'package:material_ui/material_ui.dart';

import '../models/anime.dart';
import '../theme.dart';
import 'poster_art.dart';
import 'press_card.dart';
import 'show_message.dart';

/// Sideways-scrolling row of poster cards.
class AnimeRow extends StatelessWidget {
  const AnimeRow({super.key, required this.items, this.subtitleColor = AppColors.mutedText});

  final List<Anime> items;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final anime in items)
            Padding(
              padding: EdgeInsets.only(right: anime == items.last ? 0 : 12),
              child: PressCard(
                onTap: () => showMessage(context, '${anime.title}: details are coming later'),
                child: SizedBox(
                  width: 128,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PosterArt(anime.art, width: 128, height: 176),
                      const SizedBox(height: 6),
                      Text(
                        anime.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        anime.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: subtitleColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
