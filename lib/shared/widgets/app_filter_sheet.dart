import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';

/// Opens a Classic + Plush bottom sheet shell for filter controls.
///
/// Hugs its content height up to [mainAxisMaxRatio] of the screen and renders
/// a drag handle, title (no close button), scrollable [body], and optional
/// sticky [footer] actions.
Future<T?> showAppFilterSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder bodyBuilder,
  WidgetBuilder? footerBuilder,
  Key? sheetKey,
  double mainAxisMaxRatio = 0.85,
}) {
  return showFSheet<T>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: mainAxisMaxRatio,
    useRootNavigator: true,
    builder: (context) => Container(
      key: sheetKey,
      decoration: BoxDecoration(
        color: context.visualTokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.visualTokens.modalRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: AppFilterSheetScaffold(
        title: title,
        body: bodyBuilder(context),
        footer: footerBuilder?.call(context),
      ),
    ),
  );
}

/// Inner layout scaffold for [showAppFilterSheet], also usable inside a
/// [StatefulWidget] sheet body that owns local draft state.
class AppFilterSheetScaffold extends StatelessWidget {
  const AppFilterSheetScaffold({
    super.key,
    required this.title,
    required this.body,
    this.footer,
  });

  final String title;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return SafeArea(
      top: false,
      // Use Align(heightFactor: 1) instead of ContentConstraint (Center) so
      // the sheet hugs its content height instead of expanding to maxHeight.
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: SizedBox(
                    width: 40,
                    child: FDivider(
                      style: .delta(
                        width: 4,
                        color: tokens.divider,
                        padding: .value(EdgeInsets.zero),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.lg.fontSize,
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: body,
                  ),
                ),
                if (footer != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: footer!,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
