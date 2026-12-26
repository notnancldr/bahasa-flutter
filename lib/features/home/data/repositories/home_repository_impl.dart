import '../datasources/home_local_data_source.dart';
import '../../domain/repositories/home_repository.dart';
import '../../domain/entities/home_dashboard.dart';

/// Implementation of [HomeRepository] delegating to [HomeLocalDataSource].
class HomeRepositoryImpl implements HomeRepository {
  final HomeLocalDataSource dataSource;

  const HomeRepositoryImpl({required this.dataSource});

  @override
  Future<HomeDashboard> getDashboardData() => dataSource.getDashboardData();
}
