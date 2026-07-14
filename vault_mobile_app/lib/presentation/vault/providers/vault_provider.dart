import 'package:flutter/material.dart';
import '../../../data/models/vault_item_model.dart';
import '../../../data/repositories/vault_repository.dart';
import '../../../core/utils/logger.dart';

enum VaultState { initial, loading, loaded, error }

class VaultProvider extends ChangeNotifier {
  final VaultRepository _vaultRepository;
  
  VaultState _state = VaultState.initial;
  List<VaultItemModel> _items = [];
  int _total = 0;
  int _currentPage = 1;
  final int _perPage = 20;
  String? _selectedCategory;
  String? _searchQuery;
  String? _errorMessage;

  static const _tag = 'VaultProvider';

  VaultProvider({VaultRepository? vaultRepository})
      : _vaultRepository = vaultRepository ?? VaultRepository();

  VaultState get state => _state;
  List<VaultItemModel> get items => _items;
  int get total => _total;
  bool get hasMore => _items.length < _total;
  String? get errorMessage => _errorMessage;
  String? get selectedCategory => _selectedCategory;

  List<VaultItemModel> get filteredItems {
    if (_selectedCategory == null) return _items;
    return _items.where((item) => item.category == _selectedCategory).toList();
  }

  Future<void> loadItems({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _items = [];
    }
    _state = VaultState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _vaultRepository.getVaultItems(
        page: _currentPage,
        perPage: _perPage,
        category: _selectedCategory,
        search: _searchQuery,
      );
      final itemsList = (response['items'] as List).map((e) => VaultItemModel.fromJson(e)).toList();
      
      if (refresh) {
        _items = itemsList;
      } else {
        _items.addAll(itemsList);
      }
      _total = response['total'] ?? 0;
      _state = VaultState.loaded;
    } catch (e) {
      _state = VaultState.error;
      _errorMessage = 'Failed to load vault items';
      AppLogger.error(_tag, 'Load items failed', e);
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (!hasMore || _state == VaultState.loading) return;
    _currentPage++;
    await loadItems();
  }

  void setCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
    loadItems(refresh: true);
  }

  void setSearch(String? query) {
    _searchQuery = query;
    loadItems(refresh: true);
  }

  Future<bool> createItem({required String title, required String category, required String encryptedPayload, String? coverImageFilename, String? stegoMetadata}) async {
    try {
      await _vaultRepository.createVaultItem(
        title: title, category: category, encryptedPayload: encryptedPayload,
        coverImageFilename: coverImageFilename, stegoMetadata: stegoMetadata,
      );
      await loadItems(refresh: true);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create vault item';
      AppLogger.error(_tag, 'Create item failed', e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteItem(String itemId) async {
    try {
      await _vaultRepository.deleteVaultItem(itemId);
      _items.removeWhere((item) => item.id == itemId);
      _total--;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete vault item';
      AppLogger.error(_tag, 'Delete item failed', e);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
