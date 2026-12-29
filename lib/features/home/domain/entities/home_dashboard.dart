import 'home_activity.dart';

class HomeDashboard {
  final int streakCount;
  final DateTime? activeDate;
  final bool hasDecks;
  final ReviewRecommendationItem? recommendation;
  final List<RecentActivityItem> recentActivities;

  const HomeDashboard({
    required this.streakCount,
    this.activeDate,
    required this.hasDecks,
    this.recommendation,
    this.recentActivities = const [],
  });
}
