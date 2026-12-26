class RecentActivityItem {
  final String id;
  final String title;
  final int cardsCount;
  final int timeValue;
  final String timeUnit;

  const RecentActivityItem({
    required this.id,
    required this.title,
    required this.cardsCount,
    required this.timeValue,
    required this.timeUnit,
  });
}

class ReviewRecommendationItem {
  final String id;
  final String title;
  final int? daysSinceStudy;

  const ReviewRecommendationItem({
    required this.id,
    required this.title,
    required this.daysSinceStudy,
  });
}
