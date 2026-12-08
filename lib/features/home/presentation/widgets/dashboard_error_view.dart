import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';

/// Immediate error UI with Retry button when dashboard aggregation fails.
class DashboardErrorView extends StatelessWidget {
  const DashboardErrorView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  String get _errorMessage => switch (error) {
    AppException(:final message) => message,
    _ => error.toString(),
  };

  String _diagnosticCodeLabel() {
    if (error is AppException) {
      final appError = error as AppException;
      final parts = <String>[
        if (appError.statusCode != null) 'HTTP ${appError.statusCode}',
        if (appError.rawCode != null && appError.rawCode!.isNotEmpty)
          appError.rawCode!
        else if (appError.code != null)
          appError.code!.name,
      ];
      if (parts.isNotEmpty) return parts.join(' • ');
    }
    return error.runtimeType.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Semantics(
      liveRegion: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ContentConstraint(
            maxWidth: 460,
            child: AppSurfaceCard(
              borderColor: tokens.dangerBorder,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.coralSoft,
                            borderRadius: BorderRadius.circular(
                              tokens.badgeRadius,
                            ),
                            border: Border.all(color: tokens.dangerBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                FLucideIcons.alertTriangle,
                                size: 14,
                                color: tokens.crimson,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'SYNC ERROR',
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: typography.body.xs2.fontSize,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.crimson,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _diagnosticCodeLabel(),
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: typography.body.xs2.fontSize,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Failed to load field dashboard',
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: typography.body.md.fontSize,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(height: 1, color: tokens.divider),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.paperAlt,
                      borderRadius: BorderRadius.circular(tokens.innerRadius),
                      border: Border.all(color: tokens.borderColor),
                    ),
                    child: Text(
                      _errorMessage,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: typography.body.xs.fontSize,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Check connection and retry.',
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FButton(
                        key: const Key('dashboard_retry_button'),
                        prefix: const Icon(FLucideIcons.refreshCw, size: 18),
                        onPress: onRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
