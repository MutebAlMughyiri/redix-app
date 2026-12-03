// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../words/words.dart';

const _easternDigits = '٠١٢٣٤٥٦٧٨٩';

/// A number as a person types it: no separators, and as few decimals as it needs, at most two, so 15 is 15 and 7.5 is 7.5.
String formatPlain(double number) => number.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

/// An amount in riyals as the app shows it: two decimals, thousands separators, and a negative in brackets, as 1,234.56 and (120.40) (NFR-04). It rounds half up from the four decimals the API keeps (BR-13), so 2,955.385 shows 2,955.39, though the double nearest it lies just below.
String formatMoney(double amount) {
  final tenThousandths = BigInt.parse(amount.abs().toStringAsFixed(4).replaceFirst('.', ''));
  final digits = ((tenThousandths + BigInt.from(50)) ~/ BigInt.from(100)).toString().padLeft(3, '0');
  final whole = digits.substring(0, digits.length - 2).replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  final money = '$whole.${digits.substring(digits.length - 2)}';
  return amount < 0 ? '($money)' : money;
}

/// A headline figure in riyals, ر.س after it: the home's surplus, a custody's balance, and a report's total. An amount in a list or a table stays a bare
/// number (the owner, 24 Nov 2026, redix-api findings row 392).
String formatHeadlineMoney(double amount, Words words) => '${formatMoney(amount)} ${words.accountsRiyal}';

/// The share [part] is of [whole] as the report files and the web print it: two decimals, rounded half up, 0.00% of nothing (redix-api #193, D34).
String formatShare(double part, double whole) => '${(whole == 0 ? 0 : (part * 10000 / whole).round() / 100).toStringAsFixed(2)}%';

/// What a person [typed], with any Arabic digits as Western ones, which is how the API keeps a number.
String westernDigits(String typed) => typed.replaceAllMapped(RegExp('[$_easternDigits]'), (digit) => _easternDigits.indexOf(digit[0]!).toString());

/// The number in what a person [typed], in Arabic or Western digits and with any thousands separators; not a number ([double.nan]) when it holds none.
double parseNumber(String typed) => double.tryParse(_plain(typed)) ?? double.nan;

/// Whether what a person [typed] is an amount the API keeps: a number, in Arabic or Western digits, with at most two decimals once its trailing zeros are dropped, as the
/// API's IsAcceptableMoney takes it (redix-api #107 R2). Its sign is each check's own.
bool isMoney(String typed) => !parseNumber(typed).isNaN && RegExp(r'^[^.]*(\.\d{0,2}0*)?$').hasMatch(_plain(typed));

/// What a person [typed] as a number is read from: trimmed, in Western digits, with no thousands separators, and a point for the Arabic decimal one.
String _plain(String typed) => westernDigits(typed.trim().replaceAll(',', '').replaceAll('٬', '').replaceAll('٫', '.'));

/// [amount] as a search on the phone reads it, plain and grouped (`1234.5 1,234.50`), so either way of typing it finds it (redix-app #104).
String searchableAmount(double amount) => '${formatPlain(amount)} ${formatMoney(amount)}';
