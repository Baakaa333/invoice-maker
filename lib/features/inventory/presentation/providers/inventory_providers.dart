import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../data/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref.watch(appDatabaseProvider));
});

final productSearchQueryProvider = StateProvider<String>((ref) => '');
final productLowStockOnlyProvider = StateProvider<bool>((ref) => false);

final allProductsProvider = FutureProvider<List<Product>>((ref) {
  return ref.watch(productRepositoryProvider).getAllProducts();
});

final lowStockProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  return ref.watch(allProductsProvider).whenData(
        (list) => list.where((p) => p.isLowStock).toList(),
      );
});

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() {
    final query = ref.watch(productSearchQueryProvider);
    final lowOnly = ref.watch(productLowStockOnlyProvider);
    return ref.watch(productRepositoryProvider).getAllProducts(
          searchQuery: query,
          lowStockOnly: lowOnly,
        );
  }

  Future<int> addProduct(Product product) async {
    final id = await ref.read(productRepositoryProvider).createProduct(product);
    _refresh();
    return id;
  }

  Future<void> editProduct(Product product) async {
    await ref.read(productRepositoryProvider).updateProduct(product);
    _refresh();
  }

  Future<void> adjustStock(int id, double delta) async {
    await ref.read(productRepositoryProvider).adjustStock(id, delta);
    _refresh();
  }

  Future<void> removeProduct(int id) async {
    await ref.read(productRepositoryProvider).deleteProduct(id);
    _refresh();
  }

  void _refresh() {
    ref.invalidateSelf();
    ref.invalidate(allProductsProvider);
    ref.invalidate(databaseStatsProvider);
  }
}

final productsProvider = AsyncNotifierProvider<ProductsNotifier, List<Product>>(
  ProductsNotifier.new,
);
