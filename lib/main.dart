import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/app_database.dart';
import 'core/localization/app_strings.dart';
import 'core/localization/bs_date_converter.dart';
import 'core/theme/app_theme.dart';
import 'features/business_profile/domain/entities/business_profile.dart';
import 'features/business_profile/presentation/providers/business_profile_providers.dart';
import 'features/business_profile/presentation/screens/business_settings_screen.dart';
import 'features/clients/presentation/screens/client_form_screen.dart';
import 'features/clients/presentation/screens/clients_list_screen.dart';
import 'features/dashboard/presentation/screens/smart_dashboard_screen.dart';
import 'features/inventory/presentation/screens/inventory_screen.dart';
import 'features/invoices/domain/entities/invoice.dart';
import 'features/invoices/presentation/screens/create_invoice_screen.dart';
import 'features/invoices/presentation/screens/invoices_dashboard_screen.dart';
import 'features/ledger/data/ledger_repository.dart';
import 'features/ledger/presentation/widgets/record_ledger_entry_sheet.dart';
import 'features/reminders/data/reminder_repository.dart';
import 'features/reminders/presentation/reminders_ui.dart';
import 'features/reminders/services/notification_service.dart';
import 'features/reports/presentation/screens/reports_screen.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.database;
  await DeviceNotificationService.instance.init();
  runApp(const ProviderScope(child: UnifiedAccountingApp()));
}

class UnifiedAccountingApp extends ConsumerWidget {
  const UnifiedAccountingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Arish Craft — Invoice & Karobar Khata',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const AdaptiveAccountingShell(),
    );
  }
}

/// 5-tab responsive shell (Dashboard, Parties, Invoices, Inventory, Reports)
/// with AD/BS calendar toggle, Settings, and floating + Quick Add.
class AdaptiveAccountingShell extends ConsumerStatefulWidget {
  const AdaptiveAccountingShell({super.key});

  @override
  ConsumerState<AdaptiveAccountingShell> createState() =>
      _AdaptiveAccountingShellState();
}

class _AdaptiveAccountingShellState
    extends ConsumerState<AdaptiveAccountingShell> {
  int _selectedIndex = 0;
  bool _sidebarExpanded = true;

  void _showQuickAddSheet() {
    final lang = ref.read(uiPreferencesProvider).language;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.quickAdd(lang),
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _QuickActionChip(
                    icon: Icons.receipt_long_rounded,
                    color: AppTheme.primaryIndigo,
                    label: AppStrings.createInvoice(lang),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CreateInvoiceScreen(),
                        ),
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.request_quote_outlined,
                    color: AppTheme.primaryIndigo,
                    label: 'New Estimate / Quote',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CreateInvoiceScreen(
                            initialDocType: InvoiceDocType.estimate,
                          ),
                        ),
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.south_west_rounded,
                    color: AppTheme.emeraldGreen,
                    label: AppStrings.recordPaymentIn(lang),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      RecordLedgerEntrySheet.show(
                        context,
                        initialType: LedgerEntryType.paymentIn,
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.north_east_rounded,
                    color: AppTheme.roseRed,
                    label: AppStrings.recordPaymentOut(lang),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      RecordLedgerEntrySheet.show(
                        context,
                        initialType: LedgerEntryType.paymentOut,
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.remove_circle_outline_rounded,
                    color: AppTheme.roseRed,
                    label: AppStrings.addExpense(lang),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      RecordLedgerEntrySheet.show(
                        context,
                        initialType: LedgerEntryType.expense,
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.person_add_alt_1_rounded,
                    color: AppTheme.primaryIndigo,
                    label: AppStrings.addParty(lang),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ClientFormScreen(),
                        ),
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.inventory_2_outlined,
                    color: AppTheme.emeraldGreen,
                    label: 'Add Inventory Item',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      setState(() => _selectedIndex = 3);
                      showDialog<void>(
                        context: context,
                        builder: (_) => const ProductFormDialog(),
                      );
                    },
                  ),
                  _QuickActionChip(
                    icon: Icons.notifications_active_outlined,
                    color: AppTheme.amberWarning,
                    label: 'Add Reminder',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      AddReminderDialog.show(context);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final lang = uiPrefs.language;
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final pendingReminders = ref.watch(pendingRemindersCountProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final calLabel = switch (uiPrefs.calendarMode) {
      CalendarMode.dual => 'BS+AD',
      CalendarMode.bs => 'BS',
      CalendarMode.ad => 'AD',
    };

    final titles = [
      AppStrings.dashboard(lang),
      AppStrings.parties(lang),
      AppStrings.invoices(lang),
      AppStrings.inventory(lang),
      AppStrings.reports(lang),
    ];

    final pages = [
      SmartDashboardScreen(
        onSelectTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const ClientsListScreen(),
      const InvoicesDashboardScreen(),
      const InventoryScreen(),
      const ReportsScreen(),
    ];

    final topBar = AppBar(
      leading: isDesktop
          ? IconButton(
              tooltip: _sidebarExpanded ? 'Collapse sidebar' : 'Expand sidebar',
              onPressed: () =>
                  setState(() => _sidebarExpanded = !_sidebarExpanded),
              icon: Icon(
                _sidebarExpanded
                    ? Icons.menu_open_rounded
                    : Icons.menu_rounded,
              ),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titles[_selectedIndex]),
          Text(
            '${profile.businessName}  •  ${BsDateConverter.adToBs(DateTime.now()).format(nepali: uiPrefs.isNepali)}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        Tooltip(
          message: 'Switch calendar (BS / AD / Dual)',
          child: TextButton(
            onPressed: () =>
                ref.read(uiPreferencesProvider.notifier).cycleCalendarMode(),
            child: Text(calLabel),
          ),
        ),
        IconButton(
          tooltip: 'Reminders',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RemindersScreen(),
              ),
            );
          },
          icon: Badge(
            isLabelVisible: pendingReminders > 0,
            label: Text('$pendingReminders'),
            child: const Icon(Icons.notifications_outlined),
          ),
        ),
        IconButton(
          tooltip: 'Toggle light / dark mode',
          onPressed: () {
            ref.read(themeModeProvider.notifier).state =
                themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
          },
          icon: Icon(
            themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
        IconButton(
          tooltip: AppStrings.settings(lang),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const BusinessSettingsScreen(),
              ),
            );
          },
          icon: const Icon(Icons.settings_outlined),
        ),
        const SizedBox(width: 6),
      ],
    );

    final fab = FloatingActionButton.extended(
      onPressed: _showQuickAddSheet,
      icon: const Icon(Icons.add_rounded),
      label: Text(AppStrings.quickAdd(lang)),
    );

    if (isDesktop) {
      return Scaffold(
        appBar: topBar,
        floatingActionButton: fab,
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                extended: _sidebarExpanded,
                selectedIndex: _selectedIndex,
                onDestinationSelected: (idx) =>
                    setState(() => _selectedIndex = idx),
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.space_dashboard_outlined),
                    selectedIcon: const Icon(Icons.space_dashboard_rounded),
                    label: Text(AppStrings.dashboard(lang)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.people_outline_rounded),
                    selectedIcon: const Icon(Icons.people_alt_rounded),
                    label: Text(AppStrings.parties(lang)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.receipt_long_outlined),
                    selectedIcon: const Icon(Icons.receipt_long_rounded),
                    label: Text(AppStrings.invoices(lang)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.inventory_2_outlined),
                    selectedIcon: const Icon(Icons.inventory_2_rounded),
                    label: Text(AppStrings.inventory(lang)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.bar_chart_outlined),
                    selectedIcon: const Icon(Icons.bar_chart_rounded),
                    label: Text(AppStrings.reports(lang)),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: topBar,
      floatingActionButton: fab,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colorScheme.outline, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.space_dashboard_outlined),
              selectedIcon: const Icon(Icons.space_dashboard_rounded),
              label: AppStrings.dashboard(lang),
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline_rounded),
              selectedIcon: const Icon(Icons.people_alt_rounded),
              label: AppStrings.parties(lang),
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: AppStrings.invoices(lang),
            ),
            NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2_rounded),
              label: AppStrings.inventory(lang),
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart_rounded),
              label: AppStrings.reports(lang),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: color),
      label: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      onPressed: onTap,
    );
  }
}
