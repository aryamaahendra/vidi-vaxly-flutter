import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/l10n/l10n_extensions.dart';

/// A reusable Forui text form field with optional password visibility toggle.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.prefixIcon,
    this.autofillHints,
    this.focusNode,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return FTextFormField(
      control: FTextFieldControl.managed(controller: widget.controller),
      label: Text(widget.label),
      hint: widget.hint,
      obscureText: _obscured,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      autofillHints: widget.autofillHints,
      focusNode: widget.focusNode,
      textInputAction: widget.textInputAction,
      onSubmit: widget.onFieldSubmitted,
      prefixBuilder: widget.prefixIcon != null
          ? (context, style, states) => Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: IconTheme(
                data: style.iconStyle.resolve(states),
                child: widget.prefixIcon!,
              ),
            )
          : null,
      suffixBuilder: widget.obscureText
          ? (context, style, states) => SizedBox(
              width: 48,
              height: 48,
              child: FTappable(
                onPress: () {
                  setState(() {
                    _obscured = !_obscured;
                  });
                },
                builder: (_, _, child) => child!,
                child: Center(
                  child: Icon(
                    _obscured ? RemixIcons.eye_off_line : RemixIcons.eye_line,
                    semanticLabel: _obscured
                        ? context.l10n.authShowPassword
                        : context.l10n.authHidePassword,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
