import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/utils/clinical_validators.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_segmented_control.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';

/// Demographics and administrative domicile form card for Edit Child.
class EditChildDemographicsCard extends StatelessWidget {
  const EditChildDemographicsCard({
    super.key,
    required this.wilayahScope,
    required this.nameController,
    required this.nikController,
    required this.pobController,
    required this.disabilitiesController,
    required this.contraindicationsController,
    required this.dateOfBirth,
    required this.sex,
    required this.bloodType,
    required this.onDateOfBirthChanged,
    required this.onSexChanged,
    required this.onBloodTypeChanged,
    required this.onWilayahChanged,
  });

  final String wilayahScope;
  final TextEditingController nameController;
  final TextEditingController nikController;
  final TextEditingController pobController;
  final TextEditingController disabilitiesController;
  final TextEditingController contraindicationsController;
  final DateTime? dateOfBirth;
  final ChildSex sex;
  final ChildBloodType? bloodType;
  final ValueChanged<DateTime?> onDateOfBirthChanged;
  final ValueChanged<ChildSex> onSexChanged;
  final ValueChanged<ChildBloodType?> onBloodTypeChanged;
  final ValueChanged<Wilayah?> onWilayahChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.childFormDemographicsSection,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: typography.body.lg.fontSize,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 14),
          FTextFormField(
            key: const Key('edit_child_full_name_field'),
            control: FTextFieldControl.managed(controller: nameController),
            label: Text(l10n.childFormFullNameLabel),
            hint: l10n.childFormFullNameHint,
            textInputAction: TextInputAction.next,
            validator: (v) => v == null || v.trim().isEmpty
                ? l10n.childFormFullNameRequired
                : null,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 720;
              final nikField = FTextFormField(
                key: const Key('edit_child_nik_field'),
                control: FTextFieldControl.managed(controller: nikController),
                label: Text(l10n.childFormNikLabel),
                hint: l10n.childFormOptionalHint,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (v) => ClinicalValidators.validateNik(
                  v,
                  l10n: l10n,
                  required: false,
                ),
              );

              final dobField = AppDatePickerField(
                key: const Key('edit_child_dob_picker'),
                label: l10n.childFormDobLabel,
                value: dateOfBirth,
                onChanged: onDateOfBirthChanged,
              );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: nikField),
                    const SizedBox(width: 12),
                    Expanded(child: dobField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [nikField, const SizedBox(height: 14), dobField],
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            l10n.childFormSexLabel,
            style: typography.body.xs.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          AppSegmentedControl<ChildSex>(
            options: [
              AppSegmentOption(
                value: ChildSex.male,
                label: ChildSex.male.localizedLabel(l10n),
              ),
              AppSegmentOption(
                value: ChildSex.female,
                label: ChildSex.female.localizedLabel(l10n),
              ),
            ],
            selected: sex,
            onChanged: onSexChanged,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 340;
              final pobField = FTextFormField(
                key: const Key('edit_child_pob_field'),
                control: FTextFieldControl.managed(controller: pobController),
                label: Text(l10n.childFormPlaceOfBirthLabel),
                hint: l10n.childFormOptionalHint,
                textInputAction: TextInputAction.next,
              );

              final bloodField = FSelect<ChildBloodType?>(
                key: ValueKey('edit_child_blood_dropdown_${l10n.localeName}'),
                label: Text(l10n.childFormBloodTypeLabel),
                hint: l10n.childFormBloodTypeUnknown,
                control: FSelectControl.lifted(
                  value: bloodType,
                  onChange: onBloodTypeChanged,
                ),
                items: {
                  l10n.childFormBloodTypeUnknown: null,
                  'A': ChildBloodType.a,
                  'B': ChildBloodType.b,
                  'AB': ChildBloodType.ab,
                  'O': ChildBloodType.o,
                },
              );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: pobField),
                    const SizedBox(width: 12),
                    Expanded(child: bloodField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [pobField, const SizedBox(height: 14), bloodField],
              );
            },
          ),
          const SizedBox(height: 14),
          FTextFormField(
            key: const Key('edit_child_disabilities_field'),
            control: FTextFieldControl.managed(
              controller: disabilitiesController,
            ),
            label: Text(l10n.childFormDisabilityLabel),
            hint: l10n.childFormDisabilityHint,
            maxLines: 2,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          FTextFormField(
            key: const Key('edit_child_contraindications_field'),
            control: FTextFieldControl.managed(
              controller: contraindicationsController,
            ),
            label: Text(l10n.childFormContraindicationsLabel),
            hint: l10n.childFormContraindicationsHint,
            maxLines: 2,
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: tokens.divider),
          const SizedBox(height: 14),
          CascadingWilayahPicker(
            scope: wilayahScope,
            keyPrefix: 'edit_child_wilayah_picker_',
            labelText: l10n.childFormDomicileLabel,
            onChanged: onWilayahChanged,
          ),
        ],
      ),
    );
  }
}
