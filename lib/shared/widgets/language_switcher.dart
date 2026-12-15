import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/locale_provider.dart';
import 'app_segmented_control.dart';

/// Reusable language switcher allowing Staff to switch live between
/// `Bahasa Indonesia` and `English` (always displayed in their native names).
class LanguageSwitcher extends ConsumerWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeLocale = ref.watch(localeProvider);

    return AppSegmentedControl<String>(
      key: const Key('language_switcher'),
      options: const [
        AppSegmentOption(value: 'id', label: 'Bahasa Indonesia'),
        AppSegmentOption(value: 'en', label: 'English'),
      ],
      selected: activeLocale.languageCode == 'id' ? 'id' : 'en',
      onChanged: (code) {
        ref.read(localeProvider.notifier).setLocale(Locale(code));
      },
    );
  }
}
