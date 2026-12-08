import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final String iconKey;
  final int createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.createdAt,
  });

  IconData get icon => categoryIconFromKey(iconKey);

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'iconKey': iconKey,
      'createdAt': createdAt,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map, String id) {
    final name = (map['name'] as String?)?.trim() ?? 'Lainnya';
    final iconKey = (map['iconKey'] as String?) ?? 'more_horiz';
    final createdAt = (map['createdAt'] as num?)?.toInt() ?? 0;
    return CategoryModel(
      id: id,
      name: name,
      iconKey: iconKey,
      createdAt: createdAt,
    );
  }
}

const Map<String, IconData> kCategoryIcons = {
  'restaurant': Icons.restaurant,
  'directions_car': Icons.directions_car,
  'school': Icons.school,
  'fastfood': Icons.fastfood,
  'shopping_bag': Icons.shopping_bag,
  'medical_services': Icons.medical_services,
  'account_balance_wallet': Icons.account_balance_wallet,
  'savings': Icons.savings,
  'receipt_long': Icons.receipt_long,
  'movie': Icons.movie,
  'home': Icons.home,
  'more_horiz': Icons.more_horiz,
};

const Map<String, String> kCategoryIconLabels = {
  'restaurant': 'Makan',
  'directions_car': 'Transport',
  'school': 'Kuliah',
  'fastfood': 'Jajan',
  'shopping_bag': 'Belanja',
  'medical_services': 'Kesehatan',
  'account_balance_wallet': 'Dompet',
  'savings': 'Tabungan',
  'receipt_long': 'Tagihan',
  'movie': 'Hiburan',
  'home': 'Kos/Rumah',
  'more_horiz': 'Lainnya',
};

const List<CategoryModel> kDefaultCategories = [
  CategoryModel(
    id: 'default_makanan',
    name: 'Makanan',
    iconKey: 'restaurant',
    createdAt: 1,
  ),
  CategoryModel(
    id: 'default_transportasi',
    name: 'Transportasi',
    iconKey: 'directions_car',
    createdAt: 2,
  ),
  CategoryModel(
    id: 'default_kuliah',
    name: 'Kuliah',
    iconKey: 'school',
    createdAt: 3,
  ),
  CategoryModel(
    id: 'default_jajan',
    name: 'Jajan',
    iconKey: 'fastfood',
    createdAt: 4,
  ),
  CategoryModel(
    id: 'default_lainnya',
    name: 'Lainnya',
    iconKey: 'more_horiz',
    createdAt: 5,
  ),
];

IconData categoryIconFromKey(String key) {
  return kCategoryIcons[key] ?? Icons.category_outlined;
}

IconData categoryIconByName(String category) {
  switch (category.toLowerCase()) {
    case 'makanan':
    case 'makan':
      return Icons.restaurant;
    case 'transportasi':
    case 'bensin':
      return Icons.directions_car;
    case 'kuliah':
    case 'pendidikan':
      return Icons.school;
    case 'jajan':
      return Icons.fastfood;
    case 'belanja':
      return Icons.shopping_bag;
    case 'kesehatan':
      return Icons.medical_services;
    case 'gaji':
    case 'uang saku':
      return Icons.account_balance_wallet;
    case 'tabungan':
      return Icons.savings;
    case 'tagihan':
      return Icons.receipt_long;
    case 'hiburan':
      return Icons.movie;
    case 'kos':
    case 'rumah':
      return Icons.home;
    default:
      return Icons.category_outlined;
  }
}
