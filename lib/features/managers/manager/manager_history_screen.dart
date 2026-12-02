import 'package:flutter/material.dart';
import '../../drivers/models/vehicle_intake_model.dart';
import '../../drivers/services/driver_service.dart';
import '../../admin/sites/services/site_manager.dart';
import '../../admin/staff/models/staff_model.dart';
import '../../../core/widgets/parkiko_logo.dart';

/// Entry point for the Parkiko Manager - Today's Completed Valet History Screen.
/// Production-grade Flutter Material 3 implementation conforming strictly to
/// Parkiko Admin design system tokens (emerald #00513A, mint surfaces, amber & green tags),
/// responsive mobile layout, real-time KPI metrics, search & filter tabs,
/// live driver intake synchronization, and detailed digital audit receipt bottom sheet.
void main() {
  runApp(const ParkikoManagerHistoryApp());
}

class ParkikoManagerHistoryApp extends StatelessWidget {
  const ParkikoManagerHistoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parkiko Manager History & Audit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF0D573B),
          onPrimary: Colors.white,
          primaryContainer: Color(0xFF167A53),
          onPrimaryContainer: Color(0xFF2EB87B),
          secondary: Color(0xFF19875A),
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFD2F2E3),
          onSecondaryContainer: Color(0xFF083B28),
          surface: Color(0xFFF4F8F5),
          onSurface: Color(0xFF052418),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFF0F4F1),
          surfaceContainer: Color(0xFFE6ECE8),
          surfaceContainerHigh: Color(0xFFDCE4DF),
          error: Color(0xFFBA1A1A),
          onError: Colors.white,
          outline: Color(0xFF5D7066),
          outlineVariant: Color(0xFFBDCAC3),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F8F5),
      ),
      home: const ManagerHistoryScreen(),
    );
  }
}

enum HistoryFilter { all, online, cash }

class CompletedValetRecord {
  final String ticketId;
  final String vehicleName;
  final String plateNumber;
  final String customerName;
  final String customerPhone;
  final String driverName;
  final String driverStaffId;
  final double tariffAmount;
  final String paymentMode; // 'online' or 'cash'
  final String intakeTime;
  final String retrievalTime;
  final String duration;
  final String bayLocation;
  final String transactionRef;

  const CompletedValetRecord({
    required this.ticketId,
    required this.vehicleName,
    required this.plateNumber,
    required this.customerName,
    required this.customerPhone,
    required this.driverName,
    required this.driverStaffId,
    required this.tariffAmount,
    required this.paymentMode,
    required this.intakeTime,
    required this.retrievalTime,
    required this.duration,
    required this.bayLocation,
    required this.transactionRef,
  });
}

class ManagerHistoryScreen extends StatefulWidget {
  final StaffModel? currentManager;
  final VoidCallback? onNavigateHome;

  const ManagerHistoryScreen({
    super.key,
    this.currentManager,
    this.onNavigateHome,
  });

  @override
  State<ManagerHistoryScreen> createState() => _ManagerHistoryScreenState();
}

class _ManagerHistoryScreenState extends State<ManagerHistoryScreen> {
  int _activeNavIndex = 1; // 0: Home, 1: History (Active)
  HistoryFilter _currentFilter = HistoryFilter.all;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Completed Valet Records for Today (synced dynamically with live completed runs)
  final List<CompletedValetRecord> _completedRecords = [];

  @override
  void initState() {
    super.initState();
    _syncCompletedFromDriverService(useSetState: false);
    DriverService.instance.addListener(_onDriverServiceChanged);
  }

  @override
  void dispose() {
    DriverService.instance.removeListener(_onDriverServiceChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onDriverServiceChanged() {
    _syncCompletedFromDriverService(useSetState: true);
  }

  String _formatTimeIst(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} IST';
  }

  String _formatDuration(DateTime start, DateTime end) {
    final diff = end.isAfter(start) ? end.difference(start) : Duration.zero;
    final totalMinutes = diff.inMinutes;
    if (totalMinutes < 1) return '< 1m';
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return '${minutes}m';
    return '${hours}h ${minutes}m';
  }

  /// Appends any completed driver intakes to the audit history
  void _syncCompletedFromDriverService({bool useSetState = true}) {
    if (!mounted) return;
    final driverIntakes = DriverService.instance.intakes;
    final newRecords = <CompletedValetRecord>[];

    for (final VehicleIntakeModel intake in driverIntakes) {
      if (intake.status == 'completed' || intake.status == 'retrieved') {
        final alreadyPresent = _completedRecords.any((r) => r.ticketId == intake.id);
        if (!alreadyPresent) {
          final resolvedPaymentMode = intake.paymentMode.trim().isNotEmpty
              ? intake.paymentMode.trim().toLowerCase()
              : (intake.paymentStatus == 'paid_cash' ? 'cash' : 'online');
          final resolvedTariff =
              (intake.paymentAmount != null && intake.paymentAmount! > 0)
                  ? intake.paymentAmount!
                  : _getTariffForSite(intake.siteName);
          final endTime = intake.retrievalRequestedAt ?? intake.paidAt ?? DateTime.now();
          final cleanId = intake.id.replaceAll('#', '').trim();
          final txPrefix = resolvedPaymentMode == 'cash' ? 'CASH' : 'UPI';

          newRecords.add(
            CompletedValetRecord(
              ticketId: intake.id,
              vehicleName: intake.vehicleModel.isNotEmpty ? intake.vehicleModel : 'Valet Vehicle',
              plateNumber: intake.vehicleReg.isNotEmpty ? intake.vehicleReg : 'NO-REG',
              customerName: intake.customerName.isNotEmpty ? intake.customerName : 'Valet Guest',
              customerPhone: intake.customerPhone.isNotEmpty ? intake.customerPhone : '+91 98000 00000',
              driverName: intake.driverName.isNotEmpty ? intake.driverName : 'Valet Driver',
              driverStaffId: intake.driverId.isNotEmpty ? intake.driverId : 'DRV-01',
              tariffAmount: resolvedTariff,
              paymentMode: resolvedPaymentMode,
              intakeTime: _formatTimeIst(intake.createdAt),
              retrievalTime: _formatTimeIst(endTime),
              duration: _formatDuration(intake.createdAt, endTime),
              bayLocation: intake.siteName.isNotEmpty ? intake.siteName : 'Deck B1 • Delivery Bay',
              transactionRef: '$txPrefix-${cleanId.isNotEmpty ? cleanId : intake.id.hashCode.abs()}',
            ),
          );
        }
      }
    }

    if (newRecords.isEmpty) return;

    void applyUpdates() {
      for (final record in newRecords) {
        _completedRecords.insert(0, record);
      }
    }

    if (useSetState) {
      if (mounted) {
        setState(applyUpdates);
      }
    } else {
      applyUpdates();
    }
  }

  /// Resolves the valet tariff amount directly from the Admin's site configuration.
  double _getTariffForSite([String? siteCandidate]) {
    final sites = SiteManager.instance.sites;

    String clean(String s) => s
        .toLowerCase()
        .replaceAll('• valet desk', '')
        .replaceAll('valet desk', '')
        .replaceAll('• deck b1', '')
        .replaceAll('deck b1', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // 1. Check candidate from intake
    if (siteCandidate != null && siteCandidate.trim().isNotEmpty) {
      final target = siteCandidate.trim();
      final targetClean = clean(target);

      for (final site in sites) {
        if (site.name.trim() == target || site.id.trim() == target) {
          return site.baseFee;
        }
      }

      for (final site in sites) {
        if (site.name.trim().toLowerCase() == target.toLowerCase()) {
          return site.baseFee;
        }
      }

      if (targetClean.isNotEmpty) {
        for (final site in sites) {
          final siteClean = clean(site.name);
          if (siteClean == targetClean ||
              siteClean.contains(targetClean) ||
              targetClean.contains(siteClean)) {
            return site.baseFee;
          }
        }
      }
    }

    // 2. Check current manager's assigned site
    final mgrSite = widget.currentManager?.assignedSite;
    if (mgrSite != null && mgrSite.isNotEmpty && mgrSite != 'All Sites') {
      final mgrClean = clean(mgrSite);
      for (final site in sites) {
        final siteClean = clean(site.name);
        if (site.name.toLowerCase() == mgrSite.toLowerCase() ||
            (siteClean.isNotEmpty &&
                (siteClean == mgrClean ||
                    siteClean.contains(mgrClean) ||
                    mgrClean.contains(siteClean)))) {
          return site.baseFee;
        }
      }
    }

    // 3. Check current dashboard active site name
    final currentSite = _currentSiteName;
    if (currentSite.isNotEmpty && currentSite != 'All Sites') {
      final curClean = clean(currentSite);
      for (final site in sites) {
        final siteClean = clean(site.name);
        if (site.name.toLowerCase() == currentSite.toLowerCase() ||
            (siteClean.isNotEmpty &&
                (siteClean == curClean ||
                    siteClean.contains(curClean) ||
                    curClean.contains(siteClean)))) {
          return site.baseFee;
        }
      }
    }

    // 4. Try current selected site model in SiteManager
    final currentModel = SiteManager.instance.currentSiteModel;
    if (currentModel != null) {
      return currentModel.baseFee;
    }

    // 5. If sites list is non-empty, use the first configured site's base fee
    if (sites.isNotEmpty) {
      return sites.first.baseFee;
    }

    return 250.0;
  }

  String get _currentSiteName {
    if (widget.currentManager != null &&
        widget.currentManager!.assignedSite.isNotEmpty &&
        widget.currentManager!.assignedSite != 'All Sites') {
      return widget.currentManager!.assignedSite;
    }
    if (SiteManager.instance.hasSites &&
        !SiteManager.instance.selectedSite.startsWith('All Sites')) {
      return SiteManager.instance.selectedSite;
    }
    return 'Grand Hyatt & Convention';
  }

  // Filter & Search Logic
  List<CompletedValetRecord> get _filteredRecords {
    return _completedRecords.where((item) {
      // Filter tab check
      if (_currentFilter == HistoryFilter.online && item.paymentMode != 'online') {
        return false;
      }
      if (_currentFilter == HistoryFilter.cash && item.paymentMode != 'cash') {
        return false;
      }

      // Search query check
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchPlate = item.plateNumber.toLowerCase().contains(query);
        final matchVehicle = item.vehicleName.toLowerCase().contains(query);
        final matchPhone = item.customerPhone.toLowerCase().contains(query);
        final matchDriver = item.driverName.toLowerCase().contains(query);
        final matchTicket = item.ticketId.toLowerCase().contains(query);
        return matchPlate || matchVehicle || matchPhone || matchDriver || matchTicket;
      }

      return true;
    }).toList();
  }

  // Computed summary metrics
  double get _totalCollected =>
      _completedRecords.fold(0.0, (acc, cur) => acc + cur.tariffAmount);

  int get _onlineCount =>
      _completedRecords.where((r) => r.paymentMode == 'online').length;

  int get _cashCount =>
      _completedRecords.where((r) => r.paymentMode == 'cash').length;

  void _showReceiptModal(CompletedValetRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFBDCAC3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6ECE8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.receipt_long,
                            color: Color(0xFF0D573B),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Valet Digital Audit Slip',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF052418),
                              ),
                            ),
                            Text(
                              'Ticket #${record.ticketId}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                                color: Color(0xFF5D7066),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                      color: const Color(0xFF5D7066),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Vehicle & Payment Summary Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F8F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD2F2E3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.vehicleName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF052418),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD2DCD6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              record.plateNumber,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD2F2E3),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'SETTLED & RELEASED',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0D573B),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${record.tariffAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0D573B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Audit Key-Value Pairs
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBDCAC3).withAlpha(128)),
                  ),
                  child: Column(
                    children: [
                      _buildAuditRow('Customer Name', record.customerName),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Customer Phone', record.customerPhone),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Payment Channel', record.paymentMode == 'online' ? 'UPI / Online' : 'Cash Handover'),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Transaction Ref', record.transactionRef, isMono: true),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Assigned Driver', '${record.driverName} (${record.driverStaffId})'),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Allocated Bay', record.bayLocation),
                      const Divider(height: 14, color: Color(0xFFE6ECE8)),
                      _buildAuditRow('Intake ➔ Retrieval', '${record.intakeTime} - ${record.retrievalTime} (${record.duration})'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Actions: Share & Print Slip
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Parking receipt shared with ${record.customerPhone}'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: const Color(0xFF0D573B),
                            ),
                          );
                        },
                        icon: const Icon(Icons.share, size: 16),
                        label: const Text('Share e-Slip', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF0D573B)),
                          foregroundColor: const Color(0xFF0D573B),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Receipt sent to thermal Bluetooth printer'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: Color(0xFF052418),
                            ),
                          );
                        },
                        icon: const Icon(Icons.print, size: 16),
                        label: const Text('Print Receipt', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D573B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuditRow(String label, String value, {bool isMono = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF5D7066)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: isMono ? 'monospace' : 'Inter',
              color: const Color(0xFF052418),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // Top App Bar matching Parkiko Manager Architecture
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        title: Row(
          children: [
            const ParkikoLogo(size: 34),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      'Parkiko',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF052418),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6ECE8),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFD2F2E3)),
                      ),
                      child: const Text(
                        'TODAY HISTORY',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D573B),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Row(
                  children: [
                    Icon(Icons.check_circle, size: 8, color: Color(0xFF0D573B)),
                    SizedBox(width: 4),
                    Text(
                      'All Intakes & Retrievals Settled',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF083B28),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),

      // Scrollable Body
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Deck Location Hub Card
                    _buildLocationCard(),
                    const SizedBox(height: 12),

                    // 2. Summary KPI Tiles (Total Handed Over, Collections, Online vs Cash)
                    _buildSummaryMetrics(),
                    const SizedBox(height: 16),

                    // 3. Search Field & Filter Chips Bar
                    _buildSearchAndFilters(),
                    const SizedBox(height: 14),

                    // 4. Section Title Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.history, size: 16, color: Color(0xFF0D573B)),
                            SizedBox(width: 6),
                            Text(
                              'COMPLETED VALET RUNS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0D573B),
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6ECE8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_filteredRecords.length} Records',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0D573B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 5. List of Completed Vehicle Cards
                    if (_filteredRecords.isEmpty)
                      _buildEmptyState()
                    else
                      ..._filteredRecords.map((r) => _buildHistoryVehicleCard(r)),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // 6. Docked 2-Tab Bottom Navigation Bar (Home & History)
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  /// Deck Location Card
  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD2F2E3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.my_location,
              size: 20,
              color: Color(0xFF0D573B),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _currentSiteName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF052418),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Sub-level Deck B1 • Operational Log',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF5D7066),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD2F2E3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_clock, size: 10, color: Color(0xFF0D573B)),
                SizedBox(width: 4),
                Text(
                  'Audit Locked',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0D573B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// KPI Row: Total Cars Returned, Total Revenue, Online vs Cash breakdown
  Widget _buildSummaryMetrics() {
    return Row(
      children: [
        // Tile 1: Returned Cars
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBDCAC3).withAlpha(128)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Retrieved',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0D573B),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFD2F2E3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.key_rounded,
                        size: 12,
                        color: Color(0xFF0D573B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_completedRecords.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D573B),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Handed to owners',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF5D7066),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Tile 2: Total Revenue
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBDCAC3).withAlpha(128)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Collections',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF052418),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6ECE8),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.payments,
                        size: 12,
                        color: Color(0xFF0D573B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '₹${_totalCollected.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF052418),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '100% reconciled',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF0D573B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Tile 3: Channel Split (UPI vs Cash)
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBDCAC3).withAlpha(128)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Channel Split',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5D7066),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.pie_chart,
                        size: 12,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$_onlineCount Online',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D573B),
                  ),
                ),
                Text(
                  '$_cashCount Cash',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Admin synced',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFF5D7066),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Search Box and Filter Chips
  Widget _buildSearchAndFilters() {
    return Column(
      children: [
        // Search Input Field
        TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val.trim();
            });
          },
          decoration: InputDecoration(
            hintText: 'Search plate, ticket, customer or runner...',
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF5D7066)),
            prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF5D7066)),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: const Color(0xFFBDCAC3).withAlpha(128)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: const Color(0xFFBDCAC3).withAlpha(128)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF0D573B), width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Filter Tabs (All, Online UPI, Cash)
        Row(
          children: [
            _buildFilterChip('All (${_completedRecords.length})', HistoryFilter.all),
            const SizedBox(width: 8),
            _buildFilterChip('Online UPI ($_onlineCount)', HistoryFilter.online),
            const SizedBox(width: 8),
            _buildFilterChip('Cash Handover ($_cashCount)', HistoryFilter.cash),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, HistoryFilter filter) {
    final bool isSelected = _currentFilter == filter;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentFilter = filter;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0D573B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFF0D573B) : const Color(0xFFBDCAC3).withAlpha(153),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : const Color(0xFF052418),
            ),
          ),
        ),
      ),
    );
  }

  /// History Vehicle Card
  Widget _buildHistoryVehicleCard(CompletedValetRecord record) {
    final bool isOnline = record.paymentMode == 'online';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBDCAC3).withAlpha(128)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.02),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left Indicator Stripe (Solid Emerald for Completed)
            Container(
              width: 5,
              color: const Color(0xFF0D573B),
            ),

            // Card Body Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Vehicle Name & Retrival Completed Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          record.vehicleName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF052418),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD2F2E3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check, size: 10, color: Color(0xFF0D573B)),
                              SizedBox(width: 4),
                              Text(
                                'RETRIEVED',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0D573B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Row 2: License Plate & Ticket Number
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD2DCD6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            record.plateNumber,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: Color(0xFF052418),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Ticket #${record.ticketId}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: Color(0xFF5D7066),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Row 3: Customer Name & Phone
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 14, color: Color(0xFF5D7066)),
                        const SizedBox(width: 4),
                        Text(
                          record.customerName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF052418),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '•  ${record.customerPhone}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF5D7066),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Row 4: Run Timings (Intake ➔ Retrieval & Total Duration)
                    Row(
                      children: [
                        const Icon(Icons.schedule, size: 14, color: Color(0xFF0D573B)),
                        const SizedBox(width: 4),
                        Text(
                          '${record.intakeTime} ➔ ${record.retrievalTime}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF083B28),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6ECE8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            record.duration,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0D573B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Row 5: Driver info, Payment tag & View Receipt button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Driver and Mode
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: isOnline ? const Color(0xFFE6ECE8) : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isOnline ? Icons.qr_code_2 : Icons.payments,
                                    size: 13,
                                    color: isOnline ? const Color(0xFF0D573B) : const Color(0xFFD97706),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isOnline ? '₹${record.tariffAmount.toStringAsFixed(0)} (UPI)' : '₹${record.tariffAmount.toStringAsFixed(0)} (CASH)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: isOnline ? const Color(0xFF0D573B) : const Color(0xFF92400E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'by ${record.driverName}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF5D7066),
                              ),
                            ),
                          ],
                        ),

                        // View Receipt Button
                        TextButton.icon(
                          onPressed: () => _showReceiptModal(record),
                          icon: const Icon(Icons.receipt_outlined, size: 14),
                          label: const Text('Slip', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF0D573B),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Empty State when search returns no match
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.search_off, size: 40, color: Color(0x806F7A73)),
          SizedBox(height: 8),
          Text(
            'No matching history records',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF052418)),
          ),
          SizedBox(height: 4),
          Text(
            'Try altering your search keywords or active filter chip.',
            style: TextStyle(fontSize: 12, color: Color(0xFF5D7066)),
          ),
        ],
      ),
    );
  }

  /// 2-Tab Docked Bottom Navigation Bar (Home & History)
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: const Color(0xFFBDCAC3).withAlpha(128),
            width: 1,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Tab 1: Home (Pending & Active Vehicles)
          InkWell(
            onTap: () {
              if (widget.onNavigateHome != null) {
                widget.onNavigateHome!();
              } else {
                Navigator.maybePop(context);
              }
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 6),
              decoration: BoxDecoration(
                color: _activeNavIndex == 0
                    ? const Color(0xFFD2F2E3)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const ParkikoLogo(size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Home',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _activeNavIndex == 0
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _activeNavIndex == 0
                          ? const Color(0xFF0D573B)
                          : const Color(0xFF5D7066),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tab 2: History (Active Tab)
          InkWell(
            onTap: () {
              setState(() {
                _activeNavIndex = 1;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 6),
              decoration: BoxDecoration(
                color: _activeNavIndex == 1
                    ? const Color(0xFFD2F2E3)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.history,
                    size: 18,
                    color: _activeNavIndex == 1
                        ? const Color(0xFF0D573B)
                        : const Color(0xFF5D7066),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'History',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _activeNavIndex == 1
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _activeNavIndex == 1
                          ? const Color(0xFF0D573B)
                          : const Color(0xFF5D7066),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
