/// Modelos de domínio da aplicação.
///
/// Os valores monetários são sempre guardados em **cêntimos** (int) para
/// evitar erros de arredondamento de vírgula flutuante.
library;

/// Natureza de um grupo de gestão. Define como os seus registos entram nas
/// estatísticas.
enum GroupKind {
  /// Saídas de dinheiro (ex.: Casa, Despesas da Filha).
  expense('expense', 'Despesa', 'Tipos de despesa', 'Tipo de despesa'),

  /// Entradas de dinheiro (ex.: Salário, Rendas).
  income('income', 'Receita', 'Fontes de receita', 'Fonte de receita'),

  /// Património acumulado em várias fontes (ex.: Banco, Acções).
  /// Não conta para o fluxo de caixa mensal; mostra saldo por fonte.
  capital('capital', 'Capital', 'Fontes de capital', 'Fonte de capital');

  const GroupKind(this.id, this.label, this.categoriesLabel, this.categoryLabel);

  final String id;
  final String label;
  final String categoriesLabel;
  final String categoryLabel;

  static GroupKind fromId(String id) =>
      values.firstWhere((k) => k.id == id, orElse: () => GroupKind.expense);

  /// Direção por omissão de um novo registo neste grupo.
  Direction get defaultDirection => this == GroupKind.expense ? Direction.outflow : Direction.inflow;
}

enum Direction {
  inflow('in'),
  outflow('out');

  const Direction(this.id);
  final String id;

  static Direction fromId(String id) => id == 'in' ? Direction.inflow : Direction.outflow;

  int get sign => this == Direction.inflow ? 1 : -1;
}

class FinanceGroup {
  const FinanceGroup({
    this.id,
    required this.name,
    required this.kind,
    required this.icon,
    required this.color,
    this.monthlyBudget,
    this.sortOrder = 0,
    this.archived = false,
  });

  final int? id;
  final String name;
  final GroupKind kind;
  final String icon;
  final int color;

  /// Limite (despesa) ou meta (receita/capital) mensal, em cêntimos.
  final int? monthlyBudget;
  final int sortOrder;
  final bool archived;

  FinanceGroup copyWith({
    int? id,
    String? name,
    GroupKind? kind,
    String? icon,
    int? color,
    int? Function()? monthlyBudget,
    int? sortOrder,
    bool? archived,
  }) =>
      FinanceGroup(
        id: id ?? this.id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        monthlyBudget: monthlyBudget != null ? monthlyBudget() : this.monthlyBudget,
        sortOrder: sortOrder ?? this.sortOrder,
        archived: archived ?? this.archived,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'kind': kind.id,
        'icon': icon,
        'color': color,
        'monthly_budget': monthlyBudget,
        'sort_order': sortOrder,
        'archived': archived ? 1 : 0,
      };

  factory FinanceGroup.fromMap(Map<String, Object?> m) => FinanceGroup(
        id: m['id'] as int?,
        name: m['name'] as String,
        kind: GroupKind.fromId(m['kind'] as String),
        icon: m['icon'] as String,
        color: m['color'] as int,
        monthlyBudget: m['monthly_budget'] as int?,
        sortOrder: (m['sort_order'] as int?) ?? 0,
        archived: (m['archived'] as int? ?? 0) == 1,
      );
}

/// Subdivisão de um grupo: "tipo de despesa" ou "fonte" de receita/capital.
class Category {
  const Category({
    this.id,
    required this.groupId,
    required this.name,
    required this.icon,
    required this.color,
    this.archived = false,
  });

  final int? id;
  final int groupId;
  final String name;
  final String icon;
  final int color;
  final bool archived;

  Category copyWith({int? id, int? groupId, String? name, String? icon, int? color, bool? archived}) => Category(
        id: id ?? this.id,
        groupId: groupId ?? this.groupId,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        archived: archived ?? this.archived,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'group_id': groupId,
        'name': name,
        'icon': icon,
        'color': color,
        'archived': archived ? 1 : 0,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int?,
        groupId: m['group_id'] as int,
        name: m['name'] as String,
        icon: m['icon'] as String,
        color: m['color'] as int,
        archived: (m['archived'] as int? ?? 0) == 1,
      );
}

/// Um registo/movimento financeiro.
class Entry {
  const Entry({
    this.id,
    required this.groupId,
    this.categoryId,
    required this.amount,
    required this.direction,
    required this.date,
    this.note = '',
  });

  final int? id;
  final int groupId;
  final int? categoryId;

  /// Valor positivo em cêntimos. O sentido é dado por [direction].
  final int amount;
  final Direction direction;
  final DateTime date;
  final String note;

  int get signedAmount => amount * direction.sign;

  Entry copyWith({
    int? id,
    int? groupId,
    int? Function()? categoryId,
    int? amount,
    Direction? direction,
    DateTime? date,
    String? note,
  }) =>
      Entry(
        id: id ?? this.id,
        groupId: groupId ?? this.groupId,
        categoryId: categoryId != null ? categoryId() : this.categoryId,
        amount: amount ?? this.amount,
        direction: direction ?? this.direction,
        date: date ?? this.date,
        note: note ?? this.note,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'group_id': groupId,
        'category_id': categoryId,
        'amount': amount,
        'direction': direction.id,
        'date': date.millisecondsSinceEpoch,
        'note': note,
      };

  factory Entry.fromMap(Map<String, Object?> m) => Entry(
        id: m['id'] as int?,
        groupId: m['group_id'] as int,
        categoryId: m['category_id'] as int?,
        amount: m['amount'] as int,
        direction: Direction.fromId(m['direction'] as String),
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        note: (m['note'] as String?) ?? '',
      );
}

/// Preferências do utilizador.
class AppSettings {
  const AppSettings({
    this.currencySymbol = 'Kz',
    this.symbolAfter = true,
    this.decimals = 2,
    this.themeMode = 'system',
    this.onboarded = false,
  });

  final String currencySymbol;

  /// `true` → "1 000,00 Kz"; `false` → "€ 1 000,00".
  final bool symbolAfter;
  final int decimals;

  /// 'system' | 'light' | 'dark'
  final String themeMode;
  final bool onboarded;

  AppSettings copyWith({
    String? currencySymbol,
    bool? symbolAfter,
    int? decimals,
    String? themeMode,
    bool? onboarded,
  }) =>
      AppSettings(
        currencySymbol: currencySymbol ?? this.currencySymbol,
        symbolAfter: symbolAfter ?? this.symbolAfter,
        decimals: decimals ?? this.decimals,
        themeMode: themeMode ?? this.themeMode,
        onboarded: onboarded ?? this.onboarded,
      );

  Map<String, String> toMap() => {
        'currency_symbol': currencySymbol,
        'symbol_after': symbolAfter ? '1' : '0',
        'decimals': '$decimals',
        'theme_mode': themeMode,
        'onboarded': onboarded ? '1' : '0',
      };

  factory AppSettings.fromMap(Map<String, String> m) => AppSettings(
        currencySymbol: m['currency_symbol'] ?? 'Kz',
        symbolAfter: (m['symbol_after'] ?? '1') == '1',
        decimals: int.tryParse(m['decimals'] ?? '') ?? 2,
        themeMode: m['theme_mode'] ?? 'system',
        onboarded: (m['onboarded'] ?? '0') == '1',
      );
}
