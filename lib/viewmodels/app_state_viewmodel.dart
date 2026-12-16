import 'package:flutter/material.dart';

class AppStateViewModel extends ChangeNotifier {
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  bool _isCuratorMode = false;

  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  bool get isCuratorMode => _isCuratorMode;

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleCuratorMode(bool value) {
    _isCuratorMode = value;
    notifyListeners();
  }
}
