import 'package:flutter_test/flutter_test.dart';
import 'package:parkiko/core/services/firebase_service.dart';
import 'package:parkiko/core/widgets/hud_chip.dart';
import 'package:parkiko/features/admin/staff/models/staff_model.dart';
import 'package:parkiko/features/admin/sites/models/site_model.dart';
import 'package:parkiko/features/admin/sites/models/organization_model.dart';
import 'package:parkiko/features/admin/operations/models/valet_ticket.dart';
import 'package:parkiko/features/admin/operations/models/valet_assignment_model.dart';
import 'package:parkiko/features/admin/operations/models/notification_record_model.dart';
import 'package:parkiko/features/admin/operations/services/ticket_repository.dart';
import 'package:parkiko/features/admin/operations/services/valet_assignment_repository.dart';
import 'package:parkiko/features/admin/operations/services/notification_repository.dart';
import 'package:parkiko/features/admin/operations/services/audit_repository.dart';
import 'package:parkiko/features/managers/manager/manager_payment_stats.dart';

void main() {
  setUp(() {
    TicketRepository.instance.clearInMemory();
    AuditRepository.instance.clearInMemory();
    ValetAssignmentRepository.instance.clearInMemory();
    NotificationRepository.instance.clearInMemory();
  });

  group('Database Schema & Collection Organization Tests', () {
    test('FirebaseService collection constants adhere to required database organization', () {
      expect(FirebaseService.usersCollection, equals('users'));
      expect(FirebaseService.organizationsCollection, equals('organizations'));
      expect(FirebaseService.locationsCollection, equals('locations'));
      expect(FirebaseService.sitesCollection, equals('sites'));
      expect(FirebaseService.ticketsCollection, equals('tickets'));
      expect(FirebaseService.paymentsCollection, equals('payments'));
      expect(FirebaseService.valetAssignmentsCollection, equals('valet_assignments'));
      expect(FirebaseService.notificationsCollection, equals('notifications'));
      expect(FirebaseService.auditLogsCollection, equals('audit_logs'));
      expect(FirebaseService.ticketEventsCollection, equals('ticketEvents'));
      expect(FirebaseService.intakesCollection, equals('valet_intakes'));
    });

    test('StaffModel serialization strictly excludes plaintext passwords from Firestore payload', () {
      const staff = StaffModel(
        id: 'ST-201',
        name: 'Arjun Das',
        phone: '+91 98765 43210',
        role: 'VALET',
        assignedSite: 'Terminal 1 Plaza',
        password: 'secret_pin_1234',
      );

      final firestoreMap = staff.toMap();
      expect(firestoreMap.containsKey('password'), isFalse);
      expect(firestoreMap['id'], equals('ST-201'));
      expect(firestoreMap['role'], equals('VALET'));
      expect(firestoreMap['assignedSite'], equals('Terminal 1 Plaza'));
      expect(firestoreMap['locationId'], equals('Terminal 1 Plaza'));
    });

    test('OrganizationModel and LocationModel support enterprise multi-tenancy', () {
      final org = OrganizationModel(
        id: 'org_parkiko_corp',
        name: 'Parkiko Valet Services Corp',
        locationIds: const ['loc_t1', 'loc_t2'],
        createdAt: DateTime.now(),
      );
      expect(org.isActive, isTrue);
      expect(org.toMap()['id'], equals('org_parkiko_corp'));

      final site = SiteModel(
        id: 'loc_t1',
        organizationId: 'org_parkiko_corp',
        name: 'Terminal 1 Executive Deck',
        address: 'Gate 4, Departure Level',
        totalBays: 120,
        createdAt: DateTime.now(),
      );
      final siteMap = site.toMap();
      expect(siteMap['locationId'], equals('loc_t1'));
      expect(siteMap['organizationId'], equals('org_parkiko_corp'));

      // Deserialization check
      final parsedSite = SiteModel.fromMap(siteMap);
      expect(parsedSite.id, equals('loc_t1'));
      expect(parsedSite.organizationId, equals('org_parkiko_corp'));
    });
  });

  group('Payment Integrity & Duplicate Prevention Tests', () {
    test('Payment transaction persists cash, online, and split payment details', () {
      final now = DateTime.now();
      final splitTx = ManagerPaymentRecord(
        id: 'PAY-SPLIT-001',
        ticketId: 'TKT-991',
        vehicleName: 'Mercedes-Benz E-Class',
        plateNumber: 'DL 01 AB 1234',
        amount: 300.0,
        mode: 'split',
        cashAmount: 150.0,
        onlineAmount: 150.0,
        driverName: 'Suresh Kumar',
        driverStaffId: 'ST-101',
        siteName: 'CyberHub Deck',
        locationId: 'loc_cyberhub',
        collectorId: 'MGR-501',
        referenceId: 'UPI-REF-987654',
        timestamp: now,
      );

      final map = splitTx.toMap();
      expect(map['ticketId'], equals('TKT-991'));
      expect(map['mode'], equals('split'));
      expect(map['cashAmount'], equals(150.0));
      expect(map['onlineAmount'], equals(150.0));
      expect(map['locationId'], equals('loc_cyberhub'));
      expect(map['referenceId'], equals('UPI-REF-987654'));

      final fromMap = ManagerPaymentRecord.fromMap(map);
      expect(fromMap.ticketId, equals('TKT-991'));
      expect(fromMap.cashAmount, equals(150.0));
      expect(fromMap.onlineAmount, equals(150.0));
    });

    test('ManagerPaymentStats prevents duplicate payment submissions on rapid re-tap', () {
      final stats = ManagerPaymentStats.instance;
      final initialCount = stats.totalCount;
      final initialRev = stats.totalRevenue;

      // First submission
      stats.recordPayment(
        ticketId: 'TKT-DUP-01',
        vehicleName: 'Audi A4',
        plateNumber: 'KA 03 MN 9999',
        amount: 150.0,
        mode: 'cash',
        driverName: 'Ramesh V.',
        siteName: 'Mall Deck A',
      );

      expect(stats.totalCount, equals(initialCount + 1));
      expect(stats.totalRevenue, equals(initialRev + 150.0));

      // Duplicate submission within 5 minutes for the same plate/ticket
      stats.recordPayment(
        ticketId: 'TKT-DUP-01',
        vehicleName: 'Audi A4',
        plateNumber: 'KA 03 MN 9999',
        amount: 150.0,
        mode: 'cash',
        driverName: 'Ramesh V.',
        siteName: 'Mall Deck A',
      );

      // Must remain at initialCount + 1 (not duplicated)
      expect(stats.totalCount, equals(initialCount + 1));
      expect(stats.totalRevenue, equals(initialRev + 150.0));
    });
  });

  group('Valet Assignment & Notification Repositories Tests', () {
    test('ValetAssignmentRepository assigns and completes runner tasks', () async {
      final repo = ValetAssignmentRepository.instance;
      final asgn = ValetAssignmentModel(
        id: 'asgn_test_101',
        ticketId: 'TKT-101',
        ticketNumber: '#101',
        valetId: 'VAL-007',
        valetName: 'James Valet',
        locationId: 'loc_cyberhub',
        taskType: ValetAssignmentTask.park,
        status: 'ASSIGNED',
        assignedAt: DateTime.now(),
      );

      await repo.assignTask(asgn);
      expect(repo.inMemoryAssignments.length, equals(1));
      expect(repo.inMemoryAssignments.first.valetId, equals('VAL-007'));

      await repo.completeTask('asgn_test_101');
      expect(repo.inMemoryAssignments.first.status, equals('COMPLETED'));
      expect(repo.inMemoryAssignments.first.completedAt, isNotNull);
    });

    test('NotificationRepository logs outbound customer alerts', () async {
      final repo = NotificationRepository.instance;
      final notif = NotificationRecordModel(
        id: 'notif_001',
        ticketId: 'TKT-555',
        ticketNumber: '#555',
        customerPhone: '+91 99999 88888',
        recipientName: 'Vikram Seth',
        channel: 'WHATSAPP',
        type: 'RETRIEVAL_READY',
        message: 'Your vehicle is ready at the pickup foyer.',
        timestamp: DateTime.now(),
      );

      await repo.logNotification(notif);
      expect(repo.inMemoryNotifications.length, equals(1));
      expect(repo.inMemoryNotifications.first.channel, equals('WHATSAPP'));
      expect(repo.inMemoryNotifications.first.status, equals('SENT'));
    });
  });

  group('Vehicle Operational Lifecycle & Location Isolation Tests', () {
    test('Ticket state machine transitions correctly and isolates by location', () async {
      final repo = TicketRepository.instance;
      final now = DateTime.now();

      final ticket = ValetTicket(
        id: 'tkt_iso_01',
        ticketNumber: 'TKT-001',
        licensePlate: 'MH 12 AB 1234',
        carModel: 'Hyundai Creta',
        color: 'Polar White',
        customerName: 'Ananya Sharma',
        customerPhone: '+91 98111 22233',
        siteName: 'Terminal 2',
        siteShort: 'T2',
        locationSlot: 'A-14',
        locationId: 'loc_terminal_2',
        staffName: 'Staff Admin',
        staffId: 'ADM-01',
        staffRole: 'ADMIN',
        status: OperationalStatus.available,
        statusText: 'WAITING_FOR_PICKUP',
        lifecycleStatus: TicketLifecycleStatus.waitingForPickup,
        checkInTime: now,
      );

      await repo.createTicket(ticket);

      // Verify valet from another location cannot claim this ticket
      expect(
        () => repo.acceptPickupJob(
          ticketId: ticket.id,
          valetId: 'VAL-T1-01',
          locationId: 'loc_terminal_1',
        ),
        throwsA(isA<InvalidStatusTransitionException>()),
      );

      // Valet from correct location claims successfully
      final acceptedTicket = await repo.acceptPickupJob(
        ticketId: ticket.id,
        valetId: 'VAL-T2-01',
        locationId: 'loc_terminal_2',
      );
      expect(acceptedTicket.lifecycleStatus, equals(TicketLifecycleStatus.accepted));
      expect(acceptedTicket.assignedValetId, equals('VAL-T2-01'));

      // Valet assignment was recorded in ValetAssignmentRepository
      expect(ValetAssignmentRepository.instance.inMemoryAssignments.any((a) => a.valetId == 'VAL-T2-01'), isTrue);

      // Audit event was recorded in AuditRepository
      expect(AuditRepository.instance.inMemoryEvents.any((e) => e.action == 'ACCEPT_PICKUP_JOB'), isTrue);
    });
  });
}
