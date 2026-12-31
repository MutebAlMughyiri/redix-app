// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../api.dart';
import '../api_object.dart';
import '../auth/session.dart';
import '../structure/category.dart';
import '../words/word_getters.g.dart';

/// One item's total (BR-02).
class ItemTotal {
  /// A total as the API answers it.
  ItemTotal.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      total = (json['total'] as num).toDouble(),
      entryCount = json.count('entryCount'),
      tableCount = json.count('tableCount');

  /// The item.
  final String id;

  /// Its name.
  final String name;

  /// Its purchases and contractor payments, or its revenue.
  final double total;

  /// How many approved entries it holds, and how many of its tables hold one, as its own report counts them (redix-api findings row 328); the API leaves out a count of 0.
  final int entryCount, tableCount;
}

/// One category's total (BR-03), with its items'.
class CategoryTotal {
  /// A total as the API answers it.
  CategoryTotal.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      standsAlone = json['standsAlone'] as bool,
      total = (json['total'] as num).toDouble(),
      entryCount = json.count('entryCount'),
      items = [for (final row in json['items'] as List<dynamic>) ItemTotal.fromJson(row as Map<String, dynamic>)];

  /// The category, or the item standing alone.
  final String id;

  /// Its name.
  final String name;

  /// True for an item in no category, its one item (redix-api #193, R19).
  final bool standsAlone;

  /// The sum of its items.
  final double total;

  /// How many approved entries its items hold (redix-api findings row 328); the API leaves out a count of 0.
  final int entryCount;

  /// What part of [sideTotal] it is, from 0 to 1; 0 while the side holds nothing.
  double shareOf(double sideTotal) => sideTotal <= 0 ? 0 : (total / sideTotal).clamp(0, 1);

  /// Each item's total.
  final List<ItemTotal> items;
}

/// A side of a project's figures: what came in or what went out (deep review, 9 Nov 2026).
enum SummarySide {
  /// The revenue.
  revenue(WordKey.summaryRevenue, side: Side.revenue, categoriesOf: _revenueCategories, totalOf: _revenue),

  /// The expenses.
  expenses(WordKey.summaryExpenses, side: Side.expenses, categoriesOf: _expenseCategories, totalOf: _expenses);

  const SummarySide(this.wordKey, {required this.side, required this.categoriesOf, required this.totalOf});

  /// The word naming this side: الإيرادات or المصروفات.
  final String wordKey;

  /// The side of the items it shows, whose tables its «إضافة قيد» opens on (redix-api #228 R13).
  final Side side;

  /// This side's categories in a project's figures (redix-api #225 row 647).
  final List<CategoryTotal> Function(SummaryFigures figures) categoriesOf;

  /// This side's total in a project's figures.
  final double Function(SummaryFigures figures) totalOf;
}

List<CategoryTotal> _revenueCategories(SummaryFigures figures) => figures.revenueCategories;

List<CategoryTotal> _expenseCategories(SummaryFigures figures) => figures.categories;

double _revenue(SummaryFigures figures) => figures.revenue;

double _expenses(SummaryFigures figures) => figures.expenses;

/// A project's figures at a glance (UC-049, UC-063).
class SummaryFigures {
  /// The figures as the API answers them.
  SummaryFigures.fromJson(Map<String, dynamic> json)
    : revenue = (json['revenue'] as num).toDouble(),
      sales = (json['sales'] as num).toDouble(),
      expenses = (json['expenses'] as num).toDouble(),
      netCost = (json['netCost'] as num).toDouble(),
      surplus = (json['surplus'] as num).toDouble(),
      wasReconciled = json['wasReconciled'] as bool,
      reconciliationDifference = (json['reconciliationDifference'] as num).toDouble(),
      completionPercent = (json['completionPercent'] as num).toDouble(),
      capital = (json['capital'] as num).toDouble(),
      netProfit = (json['netProfit'] as num).toDouble(),
      profitPercent = (json['profitPercent'] as num).toDouble(),
      distributions = (json['distributions'] as num).toDouble(),
      categories = [for (final row in json['categories'] as List<dynamic>) CategoryTotal.fromJson(row as Map<String, dynamic>)],
      revenueCategories = [for (final row in json['revenueCategories'] as List<dynamic>) CategoryTotal.fromJson(row as Map<String, dynamic>)];

  /// Nothing yet.
  SummaryFigures.none()
    : revenue = 0,
      sales = 0,
      expenses = 0,
      netCost = 0,
      surplus = 0,
      wasReconciled = false,
      reconciliationDifference = 0,
      completionPercent = 0,
      capital = 0,
      netProfit = 0,
      profitPercent = 0,
      distributions = 0,
      categories = const [],
      revenueCategories = const [];

  /// The revenue, the sales never in it (BR-06, redix-api #229 R4).
  final double revenue;

  /// What the units sold for, «المبيعات» (redix-api #229 D1).
  final double sales;

  /// Every approved expense.
  final double expenses;

  /// What the project cost: the expenses less the revenue, as the API works it out (BR-07, redix-api #229 R5).
  final double netCost;

  /// What the accounts should hold: the capital less the net cost, plus the sales, less the distributions (BR-07, redix-api #229 R5).
  final double surplus;

  /// What the partners put in, رأس المال (redix-api #226 D7).
  final double capital;

  /// The sales less the net cost (redix-api #229 R10).
  final double netProfit;

  /// The net profit as a part of the net cost, 0 while it is 0 (redix-api #229 R11).
  final double profitPercent;

  /// What the partners took out, توزيعات الأرباح, below zero.
  final double distributions;

  /// True once the accounts were checked against the books.
  final bool wasReconciled;

  /// The latest check's difference.
  final double reconciliationDifference;


  /// How far the work has come.
  final double completionPercent;

  /// Each category's total.
  final List<CategoryTotal> categories;

  /// Each category holding revenue items, as the structure orders them, adding up to [revenue], «المبيعات» never among them (BR-06, AC-46.7, redix-api #109, #229).
  final List<CategoryTotal> revenueCategories;
}

/// A project's summary (UC-049), read again whenever its home comes back into view.
class Summary extends ApiObject<SummaryFigures> {
  /// The summary of the project [projectId], seen through [session].
  Summary(Session session, this.projectId) : super(session, '/projects/$projectId/summary', 'summary', (json) => SummaryFigures.fromJson(json! as Map<String, dynamic>), SummaryFigures.none());

  /// The project.
  final String projectId;

  /// Read only while a card shows it, so a home with its details folded never reads it (redix-app #122 R1, R7).
  @override
  bool get readsOnlyWhileShown => true;
}
