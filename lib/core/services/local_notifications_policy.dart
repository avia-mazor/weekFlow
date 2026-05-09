enum LocalNotificationType {
  nextBlock,
  mustDoReminder,
  endOfDaySummary,
}

class LocalNotificationsPolicy {
  final bool enabledByDefault;
  final bool nextBlockEnabled;
  final bool mustDoEnabled;
  final bool endOfDayEnabled;
  final int dailyCap;
  final int quietHoursStart;
  final int quietHoursEnd;

  const LocalNotificationsPolicy({
    this.enabledByDefault = false,
    this.nextBlockEnabled = true,
    this.mustDoEnabled = true,
    this.endOfDayEnabled = true,
    this.dailyCap = 3,
    this.quietHoursStart = 22,
    this.quietHoursEnd = 7,
  });

  static const conservative = LocalNotificationsPolicy(
    enabledByDefault: false,
    nextBlockEnabled: true,
    mustDoEnabled: true,
    endOfDayEnabled: true,
    dailyCap: 3,
    quietHoursStart: 22,
    quietHoursEnd: 7,
  );

  bool isInQuietHours(DateTime now) {
    final hour = now.hour;
    if (quietHoursStart < quietHoursEnd) {
      return hour >= quietHoursStart && hour < quietHoursEnd;
    }
    return hour >= quietHoursStart || hour < quietHoursEnd;
  }

  bool allowsType(LocalNotificationType type) {
    return switch (type) {
      LocalNotificationType.nextBlock => nextBlockEnabled,
      LocalNotificationType.mustDoReminder => mustDoEnabled,
      LocalNotificationType.endOfDaySummary => endOfDayEnabled,
    };
  }
}
