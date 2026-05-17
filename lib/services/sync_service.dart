import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'database_service.dart';
import 'firestore_service.dart';

class SyncService {
  final DatabaseService _dbService = DatabaseService();
  final FirestoreService _firestoreService = FirestoreService();
  final Connectivity _connectivity = Connectivity();

  // Call this when app starts or regains internet
  Future<void> syncIfOnline(String userId) async {
    final result = await _connectivity.checkConnectivity();
    if (result == ConnectivityResult.none) return;

    await _syncProgress(userId);
  }

  // Push all unsynced progress to Firestore
  Future<void> _syncProgress(String userId) async {
    try {
      final unsynced = await _dbService.getUnsyncedProgress();

      for (final record in unsynced) {
        final courseId = record['courseId'] as String;
        final contentId = record['contentId'] as String;

        // Push to Firestore
        await _firestoreService.markContentCompleted(
          userId,
          courseId,
          contentId,
        );

        // Mark as synced locally
        await _dbService.markProgressSynced(
          userId,
          courseId,
          contentId,
        );
      }
    } catch (e) {
      // Sync failed — will retry next time
    }
  }

  // Listen for connectivity changes and auto sync
  void startListening(String userId) {
    _connectivity.onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        syncIfOnline(userId);
      }
    });
  }
}