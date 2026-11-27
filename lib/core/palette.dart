import 'package:flutter/material.dart';

/// Catálogo de ícones disponíveis para grupos e tipos.
///
/// Guardamos a *chave* (string) na base de dados e não o code point, para que
/// o "tree shaking" de ícones continue a funcionar nas builds de release.
const Map<String, IconData> kIcons = {
  'wallet': Icons.account_balance_wallet_outlined,
  'bank': Icons.account_balance_outlined,
  'savings': Icons.savings_outlined,
  'stocks': Icons.show_chart,
  'trending': Icons.trending_up,
  'payments': Icons.payments_outlined,
  'card': Icons.credit_card,
  'cash': Icons.money,
  'work': Icons.work_outline,
  'business': Icons.business_center_outlined,
  'home': Icons.home_outlined,
  'rent': Icons.key_outlined,
  'bolt': Icons.bolt,
  'water': Icons.water_drop_outlined,
  'wifi': Icons.wifi,
  'phone': Icons.smartphone,
  'food': Icons.restaurant_outlined,
  'cart': Icons.shopping_cart_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'car': Icons.directions_car_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'bus': Icons.directions_bus_outlined,
  'child': Icons.child_care,
  'family': Icons.family_restroom,
  'school': Icons.school_outlined,
  'book': Icons.menu_book_outlined,
  'health': Icons.local_hospital_outlined,
  'medicine': Icons.medication_outlined,
  'sport': Icons.fitness_center,
  'clothes': Icons.checkroom,
  'leisure': Icons.celebration_outlined,
  'travel': Icons.flight_outlined,
  'movie': Icons.movie_outlined,
  'pet': Icons.pets,
  'gift': Icons.card_giftcard,
  'church': Icons.volunteer_activism_outlined,
  'tools': Icons.build_outlined,
  'tax': Icons.receipt_long_outlined,
  'insurance': Icons.health_and_safety_outlined,
  'land': Icons.landscape_outlined,
  'gold': Icons.diamond_outlined,
  'crypto': Icons.currency_bitcoin,
  'other': Icons.category_outlined,
};

IconData iconFor(String key) => kIcons[key] ?? Icons.category_outlined;

/// Paleta de cores para grupos e tipos (ARGB).
const List<int> kColors = [
  0xFF1E88E5, // azul
  0xFF43A047, // verde
  0xFFE53935, // vermelho
  0xFFFB8C00, // laranja
  0xFF8E24AA, // roxo
  0xFF00ACC1, // ciano
  0xFFD81B60, // rosa
  0xFF6D4C41, // castanho
  0xFF3949AB, // índigo
  0xFF7CB342, // verde-lima
  0xFFFDD835, // amarelo
  0xFF546E7A, // cinza-azulado
  0xFF00897B, // verde-azulado
  0xFFF4511E, // laranja-escuro
  0xFF5E35B1, // violeta
  0xFFC0CA33, // lima
];
