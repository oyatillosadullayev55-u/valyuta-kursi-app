import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/core/state/resource.dart';
import 'package:valyuta_kursi/features/crypto/data/crypto_repository.dart';
import 'package:valyuta_kursi/features/crypto/domain/crypto_coin.dart';

class CryptoNotifier extends ResourceNotifier<List<CryptoCoin>> {
  @override
  Snapshot<List<CryptoCoin>>? readCache() =>
      ref.read(cryptoRepositoryProvider).readCache();

  @override
  Future<Snapshot<List<CryptoCoin>>> fetch() =>
      ref.read(cryptoRepositoryProvider).fetchLatest();
}

final cryptoProvider =
    NotifierProvider<CryptoNotifier, ResourceState<List<CryptoCoin>>>(
      CryptoNotifier.new,
    );
