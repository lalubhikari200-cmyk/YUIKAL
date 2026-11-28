import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'show_message.dart';

/// App name, tagline, notification button and search bar.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder searchBorder(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color),
        );

    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'YUI',
                      children: [
                        TextSpan(text: 'KAL', style: TextStyle(color: AppColors.violet)),
                      ],
                    ),
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 5),
                  ),
                  Text(
                    'Your Anime World, Connected.',
                    style: TextStyle(fontSize: 13, color: AppColors.mutedText),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => showMessage(context, 'Notifications are coming later'),
              style: IconButton.styleFrom(
                fixedSize: const Size(44, 44),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.notifications_none_rounded, size: 22, color: AppColors.lavender),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => showMessage(context, 'Search is coming in a later step'),
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Search anime...',
            hintStyle: const TextStyle(color: AppColors.mutedText),
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.violet),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            enabledBorder: searchBorder(AppColors.border),
            focusedBorder: searchBorder(AppColors.violet),
          ),
        ),
      ],
    );
  }
}
