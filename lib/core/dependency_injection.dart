import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:skillshare/features/auth/domain/repositories/auth_repository.dart';
import 'package:skillshare/features/auth/domain/use_cases/login_use_case.dart';
import 'package:skillshare/features/auth/domain/use_cases/register_use_case.dart';

import '../features/auth/infrastructure/datasources/remote/auth_remote_data_source.dart';
import '../features/auth/infrastructure/datasources/remote/auth_remote_data_source_impl.dart';
import '../features/auth/infrastructure/repositories/auth_repository_impl.dart';
import '../features/auth/application/auth_service.dart';
import '../features/groups/services/group_service.dart';
import '../features/files/services/file_service.dart';
import '../features/profile/services/student_service.dart';
import 'network/performance_interceptor.dart';
import 'constants/api_constants.dart';

final GetIt getIt = GetIt.instance;

void setupDependencies() {
  if (getIt.isRegistered<Dio>()) return;

  getIt.registerLazySingleton<Dio>(() => Dio()
    ..options.baseUrl = ApiConstants.baseUrl
    ..options.connectTimeout = const Duration(seconds: 30)
    ..options.receiveTimeout = const Duration(seconds: 30)
    ..interceptors.add(PerformanceInterceptor())
    ..interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
    )));

  getIt.registerLazySingleton<AuthRemoteDataSource>(
        () => AuthRemoteDataSourceImpl(dio: getIt<Dio>()),
  );

  getIt.registerLazySingleton<AuthRepository>(
        () => AuthRepositoryImpl(remoteDataSource: getIt<AuthRemoteDataSource>()),
  );

  getIt.registerLazySingleton<LoginUseCase>(
        () => LoginUseCase(getIt<AuthRepository>()),
  );

  getIt.registerLazySingleton<RegisterUseCase>(
        () => RegisterUseCase(getIt<AuthRepository>()),
  );

  getIt.registerLazySingleton<StudentService>(() => StudentService());
  getIt.registerLazySingleton<GroupService>(() => GroupService());
  getIt.registerLazySingleton<FileService>(() => FileService());
  getIt.registerLazySingleton<AuthService>(() => AuthService());
}