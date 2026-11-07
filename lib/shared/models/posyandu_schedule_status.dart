/// Lifecycle status for a Posyandu Schedule session.
enum PosyanduScheduleStatus {
  upcoming,
  today,
  completed;

  static PosyanduScheduleStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'UPCOMING' => PosyanduScheduleStatus.upcoming,
      'TODAY' => PosyanduScheduleStatus.today,
      'COMPLETED' => PosyanduScheduleStatus.completed,
      _ => PosyanduScheduleStatus.upcoming,
    };
  }

  String toWire() {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'UPCOMING',
      PosyanduScheduleStatus.today => 'TODAY',
      PosyanduScheduleStatus.completed => 'COMPLETED',
    };
  }

  String get label {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'Upcoming',
      PosyanduScheduleStatus.today => 'Today',
      PosyanduScheduleStatus.completed => 'Completed',
    };
  }
}
