import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/firebase_service.dart';
import '../models/valet_assignment_model.dart';

/// Repository managing valet task assignments in Firestore collection `valet_assignments`.
class ValetAssignmentRepository {
  static final ValetAssignmentRepository instance = ValetAssignmentRepository._internal();
  ValetAssignmentRepository._internal();

  final List<ValetAssignmentModel> _inMemoryAssignments = [];
  List<ValetAssignmentModel> get inMemoryAssignments => List.unmodifiable(_inMemoryAssignments);

  Future<void> assignTask(ValetAssignmentModel assignment) async {
    _inMemoryAssignments.removeWhere((a) => a.id == assignment.id);
    _inMemoryAssignments.add(assignment);

    if (FirebaseService.isInitialized) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseService.valetAssignmentsCollection)
            .doc(assignment.id)
            .set(assignment.toMap(), SetOptions(merge: true));
        debugPrint('[ValetAssignmentRepository] Assignment ${assignment.id} synced to Firestore.');
      } catch (e) {
        debugPrint('[ValetAssignmentRepository] Offline / test write notice: $e');
      }
    }
  }

  Future<void> completeTask(String assignmentId) async {
    final idx = _inMemoryAssignments.indexWhere((a) => a.id == assignmentId);
    if (idx != -1) {
      final updated = ValetAssignmentModel(
        id: _inMemoryAssignments[idx].id,
        ticketId: _inMemoryAssignments[idx].ticketId,
        ticketNumber: _inMemoryAssignments[idx].ticketNumber,
        valetId: _inMemoryAssignments[idx].valetId,
        valetName: _inMemoryAssignments[idx].valetName,
        organizationId: _inMemoryAssignments[idx].organizationId,
        locationId: _inMemoryAssignments[idx].locationId,
        taskType: _inMemoryAssignments[idx].taskType,
        status: 'COMPLETED',
        assignedAt: _inMemoryAssignments[idx].assignedAt,
        completedAt: DateTime.now(),
      );
      _inMemoryAssignments[idx] = updated;
    }

    if (FirebaseService.isInitialized) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseService.valetAssignmentsCollection)
            .doc(assignmentId)
            .update({
          'status': 'COMPLETED',
          'completedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('[ValetAssignmentRepository] Offline / test complete notice: $e');
      }
    }
  }

  void clearInMemory() {
    _inMemoryAssignments.clear();
  }
}
