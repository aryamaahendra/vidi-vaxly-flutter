import 'package:flutter/material.dart';

/// Form section for visit encounter date, estimated date toggle, and body temperature.
class VisitDateAndVitalsSection extends StatelessWidget {
  const VisitDateAndVitalsSection({
    super.key,
    required this.visitDate,
    required this.onDateSelected,
    required this.isDateEstimated,
    required this.onDateEstimatedChanged,
    required this.temperatureController,
  });

  final DateTime visitDate;
  final ValueChanged<DateTime> onDateSelected;
  final bool isDateEstimated;
  final ValueChanged<bool> onDateEstimatedChanged;
  final TextEditingController temperatureController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateFormatted =
        '${visitDate.year}-${visitDate.month.toString().padLeft(2, '0')}-${visitDate.day.toString().padLeft(2, '0')}';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Encounter Date & Vitals',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: InkWell(
                    key: const Key('visit_date_picker_button'),
                    borderRadius: BorderRadius.circular(4),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: visitDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                      );
                      if (picked != null) {
                        onDateSelected(picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Visit Date *',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.edit_calendar),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                      child: Text(
                        dateFormatted,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: const Key('temperature_field'),
                    controller: temperatureController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Temp (°C, Optional)',
                      hintText: 'e.g. 36.8',
                      suffixText: '°C',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return null;
                      final parsed = double.tryParse(val.trim());
                      if (parsed == null) return 'Invalid number';
                      if (parsed < 30.0 || parsed > 45.0) {
                        return '30.0 - 45.0 °C';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Checkbox(
                  key: const Key('is_date_estimated_checkbox'),
                  value: isDateEstimated,
                  onChanged: (val) {
                    if (val != null) {
                      onDateEstimatedChanged(val);
                    }
                  },
                ),
                GestureDetector(
                  onTap: () => onDateEstimatedChanged(!isDateEstimated),
                  child: Text(
                    'Encounter date is estimated / approximate',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
