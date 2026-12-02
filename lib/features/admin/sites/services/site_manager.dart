import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/site_model.dart';

/// Centralized Manager for Multi-Site Valet Network
/// Manages reactive state across all pages and syncs with Firestore
class SiteManager extends ChangeNotifier {
  static final SiteManager instance = SiteManager._internal();

  SiteManager._internal() {
    _initFirestoreSync();
  }

  final List<SiteModel> _sites = [];
  String _selectedSite = 'All Sites';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _firestoreSubscription;

  List<SiteModel> get sites => List.unmodifiable(_sites);
  List<String> get siteNames => _sites.map((s) => s.name).toList();
  String get selectedSite => _selectedSite;
  bool get hasSites => _sites.isNotEmpty;
  int get siteCount => _sites.length;

  int get totalActiveBays => _sites.fold<int>(0, (acc, s) => acc + s.totalBays);

  SiteModel? get currentSiteModel {
    if (_sites.isEmpty) return null;
    if (_selectedSite == 'All Sites' || _selectedSite.startsWith('All Sites')) return null;
    try {
      return _sites.firstWhere((s) => s.name == _selectedSite);
    } catch (_) {
      return null;
    }
  }

  void selectSite(String name) {
    if (_selectedSite != name) {
      _selectedSite = name;
      notifyListeners();
    }
  }

  set selectedSite(String name) {
    selectSite(name);
  }

  void addSite(SiteModel site) {
    final existingIndex = _sites.indexWhere((s) => s.id == site.id || s.name.toLowerCase() == site.name.toLowerCase());
    if (existingIndex != -1) {
      _sites[existingIndex] = site;
    } else {
      _sites.add(site);
    }

    // Maintain 'All Sites' as the primary default operational view
    if (_selectedSite == 'No Site Configured' || _selectedSite == 'No Site Selected' || _selectedSite.isEmpty) {
      _selectedSite = 'All Sites';
    }

    notifyListeners();
    _saveToFirestore(site);
  }

  void updateSite(SiteModel site) {
    final idx = _sites.indexWhere((s) => s.id == site.id);
    if (idx != -1) {
      _sites[idx] = site;
      notifyListeners();
      _saveToFirestore(site);
    }
  }

  void deleteSite(String id) {
    final removed = _sites.firstWhere(
      (s) => s.id == id,
      orElse: () => SiteModel(id: '', name: '', address: '', totalBays: 0, createdAt: DateTime.now()),
    );
    _sites.removeWhere((s) => s.id == id);
    if (_selectedSite == removed.name) {
      _selectedSite = 'All Sites';
    }
    notifyListeners();
    _deleteFromFirestore(id);
  }

  void clearAllSites() {
    _sites.clear();
    _selectedSite = 'All Sites';
    notifyListeners();
  }

  Future<void> _saveToFirestore(SiteModel site) async {
    try {
      final map = site.toMap();
      await FirebaseFirestore.instance.collection('sites').doc(site.id).set(map);
      await FirebaseFirestore.instance.collection('locations').doc(site.id).set(map).catchError((_) {});
    } catch (e) {
      debugPrint('[SiteManager] Firestore sync notice: $e');
    }
  }

  Future<void> _deleteFromFirestore(String id) async {
    try {
      await FirebaseFirestore.instance.collection('sites').doc(id).delete();
      await FirebaseFirestore.instance.collection('locations').doc(id).delete().catchError((_) {});
    } catch (e) {
      debugPrint('[SiteManager] Firestore delete notice: $e');
    }
  }

  void _initFirestoreSync() {
    try {
      _firestoreSubscription = FirebaseFirestore.instance
          .collection('sites')
          .snapshots()
          .listen(
        (snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final remoteSites = snapshot.docs.map((doc) {
              return SiteModel.fromMap(doc.data(), doc.id);
            }).toList();

            _sites.clear();
            _sites.addAll(remoteSites);

            // Ensure selected site is valid, defaulting to 'All Sites'
            if (_selectedSite.isNotEmpty && !_selectedSite.startsWith('All Sites')) {
              final exists = _sites.any((s) => s.name == _selectedSite);
              if (!exists) {
                _selectedSite = 'All Sites';
              }
            } else {
              _selectedSite = 'All Sites';
            }
            notifyListeners();
          }
        },
        onError: (err) {
          debugPrint('[SiteManager] Firestore stream inactive: $err');
        },
      );
    } catch (e) {
      debugPrint('[SiteManager] Firestore stream not initialized (offline or test environment): $e');
    }
  }

  @override
  void dispose() {
    _firestoreSubscription?.cancel();
    super.dispose();
  }
}
