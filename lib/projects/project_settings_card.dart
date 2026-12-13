// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import 'package:flutter/material.dart';

import '../accounts/accounts_screen.dart';
import '../approvals/approvals_screen.dart';
import '../auth/permission.dart';
import '../contracts/contracts_screen.dart';
import '../documents/documents_screen.dart';
import '../history/project_history_screen.dart';
import '../home/home_screen.dart';
import '../reports/item_reports_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/summary.dart';
import '../settings/payment_methods_screen.dart';
import '../suppliers/suppliers_screen.dart';
import '../ui/app_color.dart';
import '../ui/part_keys.dart';
import '../users/my_permissions_screen.dart';
import '../users/join_requests_screen.dart';
import '../users/permission_requests_screen.dart';
import '../users/users_screen.dart';
import '../words/words.dart';
import 'project.dart';
import 'project_info_screen.dart';

/// The open project's buttons, with what the signed-in user's permissions allow, four to a page, two by two, swiped sideways page by page with dots under them (the owner,
/// 11 Nov 2026), going round: on from the last page comes the first, and back from the first the last. The first page holds the four used most: Contracts, Reports, the item reports and Suppliers; then Accounts, the VAT refund, Approvals and
/// Documents, then the project's own: More info, the user's own permissions, its users and its payment methods; the project's files are on More info (the
/// owner, 8 Dec 2026). Nothing is kept: the card opens on its first page. Settings is an icon in the home's top bar. A finished project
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

  /// A button opening [path], gray with a [reason], why the user may not open it, shown on a long press (redix-api #208 R1, D14: gray, never hidden),
  /// and gray for an empty path, a screen not built yet, saying it comes in the next release when no permission is lacking (findings row 536). Its
  /// name takes two lines at most.
  Widget _button(Key key, String label, String path, [String reason = '']) => Tooltip(
    message: reason.isEmpty && path.isEmpty ? Words.of(context).commonNextRelease : reason,
    child: TextButton(
      key: key,
      style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
      onPressed: path.isEmpty || reason.isNotEmpty ? null : () => widget.onOpen(path),
      child: Text(label, key: key.label, maxLines: 2, overflow: TextOverflow.ellipsis),
    ),
  );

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
    String lacking(Permission permission) => project.lacking(permission, words);
    final buttons = [
      _button(HomeScreen.contractsKey(id), words.contractsTitle, ContractsScreen.pathOf(id), lacking(Permission.seeContracts)),
      _button(HomeScreen.reportsKey(id), words.reportsTitle, ReportsScreen.pathOf(id), lacking(Permission.seeReports)),
      _button(HomeScreen.itemReportsKey(id, SummarySide.expenses), words.summaryExpenses, ItemReportsScreen.pathOf(id, SummarySide.expenses), lacking(Permission.seeExpenses)),
      _button(HomeScreen.itemReportsKey(id, SummarySide.revenue), words.summaryRevenue, ItemReportsScreen.pathOf(id, SummarySide.revenue), lacking(Permission.seeRevenue)),
      _button(HomeScreen.suppliersKey(id), words.suppliersTitle, SuppliersScreen.pathOf(id), lacking(Permission.seeSuppliers)),
      _button(HomeScreen.accountsKey(id), words.accountsTitle, AccountsScreen.pathOf(id), lacking(Permission.seeAccounts)),
      // Grayed until the next release works on it (the owner, 12 Nov 2026); VatStatementScreen and its route stay as they are.
      _button(HomeScreen.vatKey(id), words.vatTitle, '', lacking(Permission.seeVat)),
      _button(HomeScreen.approvalsKey(id), words.approvalsTitle, ApprovalsScreen.pathOf(id), lacking(Permission.seeApprovals)),
      _button(HomeScreen.documentsKey(id), words.documentsTitle, DocumentsScreen.pathOf(id), lacking(Permission.seeDocuments)),
      _button(HomeScreen.projectInfoKey(id), words.projectInfoTitle, ProjectInfoScreen.pathOf(id)),
      _button(HomeScreen.projectHistoryKey(id), words.historyProjectTitle, ProjectHistoryScreen.pathOf(id), lacking(Permission.seeProjectHistory)),
      _button(HomeScreen.myPermissionsKey(id), words.permissionsMine, MyPermissionsScreen.pathOf(id)),
      _button(HomeScreen.usersKey(id), words.usersTitle, UsersScreen.pathOf(id), lacking(Permission.seeUsers)),
      _button(HomeScreen.permissionRequestsKey(id), words.permissionRequestsListTitle, PermissionRequestsScreen.pathOf(id), lacking(Permission.seePermissionRequests)),
      _button(HomeScreen.joinRequestsKey(id), words.joinRequestsTitle, JoinRequestsScreen.pathOf(id), lacking(Permission.seeJoinRequests)),
      _button(HomeScreen.paymentMethodsKey(id), words.paymentMethodsTitle, PaymentMethodsScreen.pathOf(id), lacking(Permission.seePaymentMethods)),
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
              title: Text('${words.projectsFinished} · ${words.projectsReadOnly}', key: HomeScreen.finishedKey(id).title),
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
