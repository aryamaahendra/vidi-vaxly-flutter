/// Query and filter status for Posyandu Schedule list requests (`GET /api/v1/posyandu-schedules`).
enum PosyanduScheduleQueryStatus {
  all,
  today,
  upcoming,
  completed;

  static PosyanduScheduleQueryStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'ALL' => PosyanduScheduleQueryStatus.all,
      'TODAY' => PosyanduScheduleQueryStatus.today,
      'UPCOMING' => PosyanduScheduleQueryStatus.upcoming,
      'COMPLETED' => PosyanduScheduleQueryStatus.completed,
      _ => PosyanduScheduleQueryStatus.all,
    };
  }

  String toWire() {
    return switch (this) {
      PosyanduScheduleQueryStatus.all => 'ALL',
      PosyanduScheduleQueryStatus.today => 'TODAY',
      PosyanduScheduleQueryStatus.upcoming => 'UPCOMING',
      PosyanduScheduleQueryStatus.completed => 'COMPLETED',
    };
  }

  String get label {
    return switch (this) {
      PosyanduScheduleQueryStatus.all => 'All',
      PosyanduScheduleQueryStatus.today => 'Today',
      PosyanduScheduleQueryStatus.upcoming => 'Upcoming',
      PosyanduScheduleQueryStatus.completed => 'Completed',
    };
  }
}
