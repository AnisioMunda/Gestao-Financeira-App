import '../core/palette.dart';
import 'models.dart';

/// Modelo de grupo sugerido no primeiro arranque. O utilizador escolhe quais
/// quer, e pode depois alterar ou apagar tudo.
class GroupTemplate {
  const GroupTemplate(this.name, this.kind, this.icon, this.color, this.categories);

  final String name;
  final GroupKind kind;
  final String icon;
  final int color;

  /// (nome, ícone)
  final List<(String, String)> categories;
}

final kTemplates = <GroupTemplate>[
  GroupTemplate('Rendimentos', GroupKind.income, 'work', kColors[1], const [
    ('Salário', 'work'),
    ('Negócio', 'business'),
    ('Rendas', 'rent'),
    ('Outros', 'other'),
  ]),
  GroupTemplate('Capital', GroupKind.capital, 'savings', kColors[8], const [
    ('Banco', 'bank'),
    ('Acções', 'stocks'),
    ('Poupança', 'savings'),
    ('Dinheiro vivo', 'cash'),
  ]),
  GroupTemplate('Casa', GroupKind.expense, 'home', kColors[0], const [
    ('Renda', 'rent'),
    ('Energia', 'bolt'),
    ('Água', 'water'),
    ('Internet e telefone', 'wifi'),
    ('Manutenção', 'tools'),
  ]),
  GroupTemplate('Alimentação', GroupKind.expense, 'food', kColors[3], const [
    ('Supermercado', 'cart'),
    ('Restaurantes', 'food'),
  ]),
  GroupTemplate('Transporte', GroupKind.expense, 'car', kColors[11], const [
    ('Combustível', 'fuel'),
    ('Transporte público', 'bus'),
    ('Manutenção', 'tools'),
  ]),
  GroupTemplate('Despesas do(a) Filho(a)', GroupKind.expense, 'child', kColors[6], const [
    ('Escola', 'school'),
    ('Saúde', 'health'),
    ('Roupa', 'clothes'),
    ('Lazer', 'leisure'),
    ('Material escolar', 'book'),
  ]),
  GroupTemplate('Saúde', GroupKind.expense, 'health', kColors[2], const [
    ('Consultas', 'health'),
    ('Farmácia', 'medicine'),
    ('Seguro', 'insurance'),
  ]),
  GroupTemplate('Lazer', GroupKind.expense, 'leisure', kColors[4], const [
    ('Saídas', 'leisure'),
    ('Viagens', 'travel'),
    ('Assinaturas', 'movie'),
  ]),
];
