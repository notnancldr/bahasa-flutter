import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_home_dashboard_usecase.dart';
import 'home_event.dart';
import 'home_state.dart';

/// BLoC orchestrating dashboard metrics and learning activity feeds for Home.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetHomeDashboardUseCase getHomeDashboardUseCase;

  HomeBloc({required this.getHomeDashboardUseCase})
    : super(const HomeInitial()) {
    on<LoadHomeDashboardEvent>(_onLoadDashboard);
    on<RefreshHomeDashboardEvent>(_onRefreshDashboard);
  }

  Future<void> _onLoadDashboard(
    LoadHomeDashboardEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(const HomeLoading());
    try {
      final dashboard = await getHomeDashboardUseCase();
      emit(HomeLoaded(dashboard));
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  Future<void> _onRefreshDashboard(
    RefreshHomeDashboardEvent event,
    Emitter<HomeState> emit,
  ) async {
    final previous = state;
    try {
      final dashboard = await getHomeDashboardUseCase();
      final today = DateTime.now();
      final activeToday = _sameDay(dashboard.activeDate, today);
      final wasActiveToday =
          previous is HomeLoaded &&
          _sameDay(previous.dashboard.activeDate, today);
      final oldCount = previous is HomeLoaded
          ? previous.dashboard.streakCount
          : null;
      final ignitionFrom =
          activeToday &&
              dashboard.streakCount > 0 &&
              !wasActiveToday &&
              oldCount != null &&
              dashboard.streakCount > oldCount
          ? oldCount
          : null;
      emit(HomeLoaded(dashboard, streakIgnitionFrom: ignitionFrom));
    } catch (e) {
      emit(HomeError(e.toString()));
    }
  }

  bool _sameDay(DateTime? left, DateTime right) =>
      left != null &&
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}
