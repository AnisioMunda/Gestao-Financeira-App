# Kumbu — Gestão de Suas Finanças

Identificador: `com.anisoft.financ`

Aplicativo Flutter de gestão financeira pessoal, **offline e sem login**. Os dados
ficam guardados apenas no telefone do utilizador (SQLite). Se o utilizador apagar a
aplicação ou limpar os seus dados, perde tudo, excepto o que tiver exportado num backup.

## Conceitos

| Conceito | O que é | Exemplos |
|---|---|---|
| **Grupo** | Forma como o utilizador organiza as finanças. Criado e configurado por ele. | Casa, Capital, Despesas da Filha, Negócio |
| **Natureza do grupo** | *Despesa* (saídas), *Receita* (entradas) ou *Capital* (património por fonte). | — |
| **Tipo / Fonte** | Subdivisão de um grupo, também criada pelo utilizador. | Escola, Saúde (Filha) · Banco, Acções (Capital) |
| **Registo** | Um movimento: valor, data, tipo, descrição. | 15 000 Kz · Escola · 3 Nov |

Regras das estatísticas:

- Grupos de **Despesa** e **Receita** formam o fluxo de caixa mensal (receitas − despesas = saldo).
- Num grupo de despesa, um registo marcado como *reembolso* reduz o total gasto.
- Grupos de **Capital** não são receita nem despesa: cada registo é uma entrada
  (depósito/valorização) ou saída (levantamento/perda), e a app mostra o saldo acumulado
  por fonte e a evolução do património.
- Cada grupo pode ter um **orçamento mensal**: limite (despesa) ou meta (receita/capital).

## Funcionalidades

- Primeiro arranque: escolha da moeda e de grupos-modelo (ou começar do zero).
- Grupos e tipos com nome, ícone e cor à escolha; arquivar ou apagar.
- Registos com pesquisa e filtros por mês e grupo; deslizar para apagar, com opção de desfazer.
- **Início**: saldo do mês, património, alertas, orçamentos, gastos por grupo.
- **Estatísticas** (período configurável: mês, 3/6 meses, ano, tudo, intervalo à escolha):
  - conclusões automáticas: onde gasta mais, variação face ao período anterior,
    grupo que mais aumentou, taxa de poupança, média diária, maior despesa, orçamentos;
  - gastos por grupo e por tipo (barras ordenadas);
  - evolução mensal de receitas e despesas (com vista em tabela);
  - receitas por grupo, capital por fonte, evolução do património em 12 meses.
- Configurações: símbolo e posição da moeda, casas decimais, tema claro/escuro,
  **exportar/importar backup (JSON)**, apagar todos os dados.

## Estrutura

```
lib/
  core/      formatação de moeda, períodos, ícones e cores
  data/      modelos, repositório SQLite, estatísticas, backup, modelos iniciais
  state/     FinanceStore (ChangeNotifier + provider)
  ui/        ecrãs: onboarding, início, registos, estatísticas, grupos, configurações
test/        testes de moeda, estatísticas, base de dados/backup e fluxo da interface
```

Os valores são guardados em cêntimos (inteiros), para evitar erros de arredondamento.

## Executar

```bash
flutter pub get
flutter run          # com um telefone ou emulador ligado
flutter test         # testes
```
