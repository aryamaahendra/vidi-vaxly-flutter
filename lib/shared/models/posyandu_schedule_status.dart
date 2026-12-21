/// Lifecycle status for a Posyandu Schedule session.
enum PosyanduScheduleStatus {
  upcoming,
  today,
  completed,
  unknown;

  static PosyanduScheduleStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'UPCOMING' => PosyanduScheduleStatus.upcoming,
      'TODAY' => PosyanduScheduleStatus.today,
      'COMPLETED' => PosyanduScheduleStatus.completed,
      _ => PosyanduScheduleStatus.unknown,
    };
  }

  String toWire() {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'UPCOMING',
      PosyanduScheduleStatus.today => 'TODAY',
      PosyanduScheduleStatus.completed => 'COMPLETED',
      PosyanduScheduleStatus.unknown => 'UNKNOWN',
    };
  }

  String get label {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'Upcoming',
      PosyanduScheduleStatus.today => 'Today',
      PosyanduScheduleStatus.completed => 'Completed',
      PosyanduScheduleStatus.unknown => 'Unknown',
    };
  }
}
