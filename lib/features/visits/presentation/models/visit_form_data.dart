import 'package:material_ui/material_ui.dart';

/// Form state for a single administered dose row in the clinical visit encounter.
class AdministeredDoseRowData {
  AdministeredDoseRowData({
    required this.id,
    this.vaccineId,
    this.doseNumber = 1,
    this.vaccineDoseScheduleId,
    String lotBatch = '',
    this.recordId,
  }) : lotBatchController = TextEditingController(text: lotBatch);

  final String id;
  String? vaccineId;
  int doseNumber;
  String? vaccineDoseScheduleId;
  final TextEditingController lotBatchController;
  final String? recordId;
  void dispose() {
    lotBatchController.dispose();
  }
}

/// Form state for KIPI report adverse event entry in the clinical visit encounter.
class KipiReportRowData {
  KipiReportRowData({
    required this.id,
    this.immunizationRecordId,
    this.reactionTypeId,
    String notes = '',
  }) : notesController = TextEditingController(text: notes);

  final String id;
  String? immunizationRecordId;
  String? reactionTypeId;
  final TextEditingController notesController;

  void dispose() {
    notesController.dispose();
  }
}
