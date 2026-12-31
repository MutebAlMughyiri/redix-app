// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../structure/side.dart';
import '../words/word_getters.g.dart';
import 'summary.dart';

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
