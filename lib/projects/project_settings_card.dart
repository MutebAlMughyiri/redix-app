// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../accounts/accounts_screen.dart';
import '../approvals/approvals_screen.dart';
import '../contracts/contracts_screen.dart';
import '../documents/documents_screen.dart';
import '../history/project_history_screen.dart';
import '../home/home_screen.dart';
import '../reports/item_report_screen.dart';
import '../reports/item_reports_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/summary.dart';
import '../reports/vat_statement_screen.dart';
import '../settings/payment_methods_screen.dart';
import '../structure/category.dart';
import '../suppliers/suppliers_screen.dart';
import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../ui/reasoned_button.dart';
import '../users/my_permissions_screen.dart';
import '../users/join_requests_screen.dart';
import '../users/permission_requests_screen.dart';
import '../users/users_screen.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';
import 'screen_needs.dart';
import '../format/parts_line.dart';

/// Every button of the open project, each one shown and gray with its reason without its permission (redix-api #208), four to a page, two by two, swiped
/// sideways page by page with dots under them (the owner, 11 Nov 2026), going round: on from the last page comes the first, and back from the first the
/// last. The first page holds the four used most: Contracts, Reports and the expense and revenue item reports; then the two built-in items, رأس المال and
/// توزيعات الأرباح (redix-api #226 A2), Suppliers and Accounts; then the VAT statement, Approvals, Documents and More info; then the project's history, the
/// user's own permissions, its users and the permission requests; then the join requests and its payment methods. The project's files are on More info (the owner, 8 Dec 2026). Nothing is kept: the card opens on its first page. Settings is an icon in the home's top bar. A finished project
/// says first, in one line, that it is read-only (redix-api 93).
class ProjectSettingsCard extends StatefulWidget {
  /// The card of [project], calling [onOpen] with the route of the screen a button opens.
  const ProjectSettingsCard({super.key, required this.project, required this.onOpen});

  /// The project this card shows.
  final Project project;

  /// Opens the screen at a route of the project.
  final ValueChanged<String> onOpen;

  /// How many buttons a page holds.
  static const perPage = 4;

  @override
  State<ProjectSettingsCard> createState() => _ProjectSettingsCardState();
}

class _ProjectSettingsCardState extends State<ProjectSettingsCard> {
  var _page = 0;

  /// Far from both ends, on a multiple of every page count the card can have (one to six), so it opens on the first page and goes round either way.
  final _pages = PageController(initialPage: 12000);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// A button opening [path], gray with why the user may not open the screen at the route [route], as [screenNeeds] says of it on [side] or for a built-in
  /// [builtIn] item, shown on a long press (redix-api #208 R1, D14: gray, never hidden), and gray for an empty path, a screen not built yet,
  /// saying it comes in the next release when no permission is lacking (findings row 536). Its name takes two lines at most.
  Widget _button(Key key, String label, String path, String route, {SummarySide side = SummarySide.expenses, BuiltIn builtIn = BuiltIn.none}) {
    final words = Words.of(context);
    final lacking = widget.project.lackingAny(screenNeeds(route, side: side, builtIn: builtIn), words);
    return reasonedButton(
      TextButton.new,
      key,
      label,
      path.isEmpty ? null : () => widget.onOpen(path),
      reason: lacking.isEmpty && path.isEmpty ? words.commonNextRelease : lacking,
      style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
      maxLines: 2,
    );
  }

  /// [buttons] two to a row, in two rows sharing the page's height.
  Widget _twoByTwo(List<Widget> buttons) => Column(
    children: [
      for (var index = 0; index < ProjectSettingsCard.perPage; index += 2)
        Expanded(
          child: Row(
            children: [
              for (final at in [index, index + 1]) Expanded(child: at < buttons.length ? buttons[at] : const SizedBox.shrink()),
            ],
          ),
        ),
    ],
  );

  /// A row's height: a button's name on two lines at the phone's text size, and the button's own padding above and below.
  double _rowHeight(BuildContext context) {
    final label = Theme.of(context).textTheme.labelLarge!;
    return MediaQuery.textScalerOf(context).scale(label.fontSize!) * label.height! * 2 + 16;
  }

  @override
  Widget build(BuildContext context) {
    final words = Words.of(context);
    final project = widget.project;
    final id = project.id;
    final buttons = [
      _button(HomeScreen.contractsKey(id), words.contractsTitle, ContractsScreen.pathOf(id), ContractsScreen.path),
      _button(HomeScreen.reportsKey(id), words.reportsTitle, ReportsScreen.pathOf(id), ReportsScreen.path),
      _button(HomeScreen.itemReportsKey(id, SummarySide.expenses), words.summaryExpenses, ItemReportsScreen.pathOf(id, SummarySide.expenses), ItemReportsScreen.path),
      _button(HomeScreen.itemReportsKey(id, SummarySide.revenue), words.summaryRevenue, ItemReportsScreen.pathOf(id, SummarySide.revenue), ItemReportsScreen.path, side: SummarySide.revenue),
      for (final (itemId, word, builtIn) in [
        (project.capitalItemId, words.itemsCapital, BuiltIn.capital),
        (project.distributionsItemId, words.itemsDistributions, BuiltIn.distributions),
        (project.salesItemId, words.itemsSales, BuiltIn.sales),
      ])
        _button(HomeScreen.builtInKey(id, itemId), word, ItemReportScreen.pathOf(id, itemId), ItemReportScreen.path, builtIn: builtIn),
      _button(HomeScreen.suppliersKey(id), words.suppliersTitle, SuppliersScreen.pathOf(id), SuppliersScreen.path),
      _button(HomeScreen.accountsKey(id), words.accountsTitle, AccountsScreen.pathOf(id), AccountsScreen.path),
      // Grayed until the next release works on it (the owner, 12 Nov 2026); VatStatementScreen and its route stay as they are.
      _button(HomeScreen.vatKey(id), words.vatTitle, '', VatStatementScreen.path),
      _button(HomeScreen.approvalsKey(id), words.approvalsTitle, ApprovalsScreen.pathOf(id), ApprovalsScreen.path),
      _button(HomeScreen.documentsKey(id), words.documentsTitle, DocumentsScreen.pathOf(id), DocumentsScreen.path),
      _button(HomeScreen.projectInfoKey(id), words.projectInfoTitle, ProjectInfoScreen.pathOf(id), ProjectInfoScreen.path),
      _button(HomeScreen.projectHistoryKey(id), words.historyProjectTitle, ProjectHistoryScreen.pathOf(id), ProjectHistoryScreen.path),
      _button(HomeScreen.myPermissionsKey(id), words.permissionsMine, MyPermissionsScreen.pathOf(id), MyPermissionsScreen.path),
      _button(HomeScreen.usersKey(id), words.usersTitle, UsersScreen.pathOf(id), UsersScreen.path),
      _button(HomeScreen.permissionRequestsKey(id), words.permissionRequestsListTitle, PermissionRequestsScreen.pathOf(id), PermissionRequestsScreen.path),
      _button(HomeScreen.joinRequestsKey(id), words.joinRequestsTitle, JoinRequestsScreen.pathOf(id), JoinRequestsScreen.path),
      _button(HomeScreen.paymentMethodsKey(id), words.paymentMethodsTitle, PaymentMethodsScreen.pathOf(id), PaymentMethodsScreen.path),
    ];
    final pages = [for (var start = 0; start < buttons.length; start += ProjectSettingsCard.perPage) buttons.skip(start).take(ProjectSettingsCard.perPage).toList()];
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (project.isFinished) ...[
            ListTile(
              key: HomeScreen.finishedKey(id),
              dense: true,
              title: Text(partsLine([words.projectsFinished, words.projectsReadOnly]), key: HomeScreen.finishedKey(id).title),
            ),
            const Divider(height: 1),
          ],
          SizedBox(
            height: _rowHeight(context) * 2,
            child: PageView.builder(
              key: HomeScreen.settingsPagesKey(id),
              controller: _pages,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) => Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: _twoByTwo(pages[index % pages.length])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                for (var index = 0; index < pages.length; index++)
                  AnimatedContainer(
                    key: HomeScreen.settingsDotKey(id, index),
                    duration: kThemeAnimationDuration,
                    width: index == _page % pages.length ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(color: (index == _page % pages.length ? AppColor.brand : AppColor.frame).of(context), borderRadius: BorderRadius.circular(3)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
