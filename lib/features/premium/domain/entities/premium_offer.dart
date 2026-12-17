import 'package:equatable/equatable.dart';

/// The Premium product as the store sells it.
class PremiumOffer extends Equatable {
  /// Constructor
  const PremiumOffer({required this.priceLabel, required this.title});

  /// Price already formatted by the store, such as "R$ 19,90"
  final String priceLabel;

  /// Product name from the store
  final String title;

  @override
  List<Object?> get props => [priceLabel, title];
}
