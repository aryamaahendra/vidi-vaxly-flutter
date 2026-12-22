import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Guardian section matching ChildDetailPage.tsx:
/// External "Guardians" heading followed by a divided surface card of linked guardians.
class GuardianCard extends StatelessWidget {
  const GuardianCard({super.key, required this.child});

  final ChildDetail child;

  void _copyPhone(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.guardiansCopiedPhone(phone)),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final guardians = child.guardians;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.guardiansSectionTitle,
          style: AppTheme.displayTextStyle(
            context,
            fontSize: 16,
            color: tokens.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (guardians.isEmpty)
          AppSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.guardiansEmpty,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
          )
        else
          AppSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < guardians.length; i++) ...[
                  if (i > 0) Container(height: 1, color: tokens.divider),
                  _GuardianRow(
                    guardian: guardians[i],
                    relationshipLabel: guardians[i].relationshipType
                        .localizedLabel(l10n),
                    onCopyPhone: guardians[i].phone != null
                        ? () => _copyPhone(context, guardians[i].phone!)
                        : null,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _GuardianRow extends StatelessWidget {
  const _GuardianRow({
    required this.guardian,
    required this.relationshipLabel,
    this.onCopyPhone,
  });

  final ChildGuardian guardian;
  final String relationshipLabel;
  final VoidCallback? onCopyPhone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final nikValue = guardian.nik?.trim();
    final phoneValue = guardian.phone?.trim();
    final addressValue = guardian.address?.trim();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                guardian.name,
                key: Key('guardian_name_${guardian.id}'),
                style: typography.body.sm.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
              Text(
                '($relationshipLabel)',
                style: typography.body.xs.copyWith(
                  fontStyle: FontStyle.italic,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _GuardianFieldRow(
            label: l10n.guardiansNikLabel,
            value: (nikValue != null && nikValue.isNotEmpty) ? nikValue : '—',
            isMono: true,
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  l10n.guardiansPhoneLabel,
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
              ),
              const SizedBox(width: 8),
              if (phoneValue != null &&
                  phoneValue.isNotEmpty &&
                  onCopyPhone != null)
                Flexible(
                  child: FTappable(
                    onPress: onCopyPhone,
                    builder: (_, _, child) => child!,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              phoneValue,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: 12,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            RemixIcons.file_copy_line,
                            size: 14,
                            color: tokens.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: Text(
                    '—',
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.ink,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          _GuardianFieldRow(
            label: l10n.guardiansAddressLabel,
            value: (addressValue != null && addressValue.isNotEmpty)
                ? addressValue
                : '—',
          ),
        ],
      ),
    );
  }
}

class _GuardianFieldRow extends StatelessWidget {
  const _GuardianFieldRow({
    required this.label,
    required this.value,
    this.isMono = false,
  });

  final String label;
  final String value;
  final bool isMono;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: isMono
                ? AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    color: tokens.ink,
                  )
                : typography.body.xs.copyWith(color: tokens.ink),
          ),
        ),
      ],
    );
  }
}
