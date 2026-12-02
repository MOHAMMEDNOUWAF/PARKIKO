import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../firebase_options.dart';

/// Centralized service managing Firebase initialization and collection constants.
/// Gracefully handles local offline/test environments where native channels or credentials
/// are absent.
class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;

  /// Initializes Firebase Core with [DefaultFirebaseOptions.currentPlatform].
  /// Returns `true` if connected successfully, or `false` when running in offline fallback mode.
  static Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 4));
      _isInitialized = true;
      debugPrint('[FirebaseService] Firebase initialized successfully.');
      return true;
    } catch (e) {
      debugPrint(
        '[FirebaseService] Running in resilient offline mode: $e',
      );
      _isInitialized = false;
      return false;
    }
  }

  // Firestore collection paths - Standardized Core Schema
  static const String ticketsCollection = 'tickets';
  static const String locationsCollection = 'locations';
  static const String sitesCollection = 'sites'; // Backward-compatible alias for locations
  static const String organizationsCollection = 'organizations';
  static const String staffCollection = 'staff';
  static const String usersCollection = 'users';
  static const String userMappingsCollection = 'user_mappings';
  static const String paymentsCollection = 'payments';
  static const String valetAssignmentsCollection = 'valet_assignments';
  static const String notificationsCollection = 'notifications';
  static const String auditLogsCollection = 'audit_logs';
  static const String ticketEventsCollection = 'ticketEvents'; // Backward-compatible alias for audit_logs
  static const String intakesCollection = 'valet_intakes';
  static const String vehicleConditionsCollection = 'vehicle_conditions';
  static const String keyRecordsCollection = 'key_records';

  /// Number of days customer intake, ticket, and vehicle records are retained in the database.
  static const int customerDataRetentionDays = 90;
}
