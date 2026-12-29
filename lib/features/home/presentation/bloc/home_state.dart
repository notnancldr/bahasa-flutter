import 'package:flutter/foundation.dart';

import '../../domain/entities/home_dashboard.dart';

@immutable
sealed class HomeState {
  const HomeState();
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final HomeDashboard dashboard;
  final int? streakIgnitionFrom;

  const HomeLoaded(this.dashboard, {this.streakIgnitionFrom});
}

class HomeError extends HomeState {
  final String message;

  const HomeError(this.message);
}
