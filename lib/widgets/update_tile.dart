import 'package:material_ui/material_ui.dart';

import '../models/anime.dart';
import '../theme.dart';
import 'poster_art.dart';
import 'press_card.dart';
import 'show_message.dart';

/// One line in the "Recently Updated" list.
class UpdateTile extends StatelessWidget {
  const UpdateTile(this.update, {super.key});

  final EpisodeUpdate update;

  @override
  Widget build(BuildContext context) {
    return PressCard(
      onTap: () => showMessage(context, '${update.title}: details are coming later'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            PosterArt(update.art, width: 56, height: 68, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(update.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(update.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.mutedText)),
                ],
              ),
            ),
            if (update.isNew)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A1B52),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'NEW',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.lavender),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
