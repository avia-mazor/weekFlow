class EncouragementService {
  EncouragementService._();

  /// Returns a calm achievement-based reinforcement line.
  static String? buildMessage({
    required double dayProgress,
    required int completedMustDo,
    required int totalMustDo,
    required int carryOverCount,
    required double overloadScore,
  }) {
    if (totalMustDo > 0 && completedMustDo == totalMustDo) {
      return 'השלמת את כל פריטי החובה של היום.';
    }

    if (overloadScore >= 0.75 && carryOverCount == 0 && dayProgress >= 0.5) {
      return 'שמירה על יציבות גם ביום עמוס.';
    }

    if (dayProgress >= 0.8) {
      return 'התקדמות גבוהה ביחס לתכנון היומי.';
    }

    if (dayProgress >= 0.5) {
      return 'היום מתקדם בקצב עקבי.';
    }

    return null;
  }
}
