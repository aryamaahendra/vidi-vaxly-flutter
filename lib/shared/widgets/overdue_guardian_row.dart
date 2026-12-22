import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/localized_text.dart';
import '../l10n/enum_localizer.dart';
import '../models/overdue.dart';

class OverdueGuardianRow extends StatelessWidget {
  const OverdueGuardianRow({
    super.key,
    required this.guardian,
    required this.copyButtonKey,
  });

  final OverdueGuardian guardian;
  final Key copyButtonKey;
  void _copyPhoneNumber(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.overdueCardCopiedPhone(phone)),
      icon: const Icon(RemixIcons.check_line),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.theme;
    final tokens = context.visualTokens;
    final hasRelationship =
        guardian.relationship != null &&
        guardian.relationship!.trim().isNotEmpty;
    final label = hasRelationship
        ? '${guardian.name} (${localizeGuardianRelationship(guardian.relationship!, l10n)})'
        : guardian.name;
    final phone = guardian.phone?.trim();
    final hasPhone = phone != null && phone.isNotEmpty;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          label,
          style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
        ),
        if (hasPhone)
          Semantics(
            button: true,
            label: l10n.overdueCardCopyPhoneSemantics(phone),
            child: FTappable(
              key: copyButtonKey,
              onPress: () => _copyPhoneNumber(context, phone),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          phone,
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: theme.typography.body.xs.fontSize,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ExcludeSemantics(
                        child: Icon(
                          RemixIcons.file_copy_line,
                          size: 16,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
