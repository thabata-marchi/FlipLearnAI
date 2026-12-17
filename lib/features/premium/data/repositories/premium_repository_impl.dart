import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/features/premium/data/datasources/premium_datasource.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';

/// Implementation of [PremiumRepository]
class PremiumRepositoryImpl implements PremiumRepository {
  /// Constructor
  PremiumRepositoryImpl({required this.dataSource});

  /// RevenueCat (or unavailable) data source
  final PremiumDataSource dataSource;

  @override
  Future<Either<Failure, bool>> identify(String? userId) =>
      _guard(() => dataSource.identify(userId));

  @override
  Stream<bool> premiumChanges() => dataSource.premiumChanges();

  @override
  Future<Either<Failure, PremiumOffer>> getOffer() =>
      _guard(dataSource.getOffer);

  @override
  Future<Either<Failure, bool>> purchase() => _guard(dataSource.purchase);

  @override
  Future<Either<Failure, bool>> restore() => _guard(dataSource.restore);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on PremiumException catch (e) {
      return Left(PremiumFailure(e.message, code: e.code));
    } on Exception {
      return Left(PremiumFailure('Store error. Please try again.'));
    }
  }
}
