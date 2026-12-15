import 'school_models.dart';

abstract final class GradeCalculator {
  static double? weightedAverage(Iterable<Grade> grades) {
    final entries = grades.toList(growable: false);
    if (entries.isEmpty) return null;

    var totalWeight = 0.0;
    var weightedScore = 0.0;
    for (final grade in entries) {
      validate(
        score: grade.score,
        maxScore: grade.maxScore,
        weight: grade.weight,
      );
      totalWeight += grade.weight;
      weightedScore += grade.score / grade.maxScore * 100 * grade.weight;
    }
    return weightedScore / totalWeight;
  }

  static double gpaForPercentage(double percentage) {
    if (!percentage.isFinite || percentage < 0 || percentage > 100) {
      throw const FormatException('Percentage must be between 0 and 100.');
    }
    if (percentage >= 90) return 4;
    if (percentage >= 80) return 3;
    if (percentage >= 70) return 2;
    if (percentage >= 60) return 1;
    return 0;
  }

  static void validate({
    required double score,
    required double maxScore,
    required double weight,
  }) {
    if (!score.isFinite ||
        !maxScore.isFinite ||
        !weight.isFinite ||
        maxScore <= 0 ||
        score < 0 ||
        score > maxScore ||
        weight <= 0 ||
        weight > 1) {
      throw const FormatException(
        'Enter a score within the maximum and a weight greater than 0% up to 100%.',
      );
    }
  }
}
