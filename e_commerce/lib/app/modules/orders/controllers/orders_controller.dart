import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'package:e_commerce/app/core/services/auth_service.dart';
import 'package:e_commerce/app/data/models/order_model.dart';

/// ViewModel Riwayat Pesanan Pengguna (Sesi 10: Real-time Cloud Firestore)
class OrdersController extends GetxController {
  // Daftar filter status pesanan
  static const filterTabs = ['Semua', 'Diproses', 'Dikirim', 'Selesai'];

  // State reaktif
  final orders = <OrderModel>[].obs;
  final isLoading = true.obs;
  final selectedTab = 0.obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSubscription;

  @override
  void onInit() {
    super.onInit();
    initOrderStream();
  }

  @override
  void onClose() {
    // SANGAT PENTING: batalkan langganan stream saat controller dihancurkan,
    // supaya tidak ada zombie listener (memory leak).
    _ordersSubscription?.cancel();
    super.onClose();
  }

  /// Inisialisasi real-time stream pesanan dari Cloud Firestore
  void initOrderStream({FirebaseFirestore? firestore, String? userId}) {
    isLoading.value = true;
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      String currentUserId = userId ?? '';
      if (currentUserId.isEmpty && Get.isRegistered<AuthService>()) {
        currentUserId = AuthService.to.currentUserId.value;
      }

      if (currentUserId.isEmpty) {
        isLoading.value = false;
        return;
      }

      // Rantai Firestore: collection -> where (filter per user) -> snapshots (stream) -> listen
      _ordersSubscription = db
          .collection('orders')
          .where('userId', isEqualTo: currentUserId)
          .snapshots()
          .listen(
            (snapshot) {
              final fetched = snapshot.docs.map((doc) {
                return OrderModel.fromMap(doc.data(), doc.id);
              }).toList();

              // Urutkan terbaru di atas secara lokal (menghindari indeks komposit di server)
              fetched.sort((a, b) => b.createdAt.compareTo(a.createdAt));

              // Update list reaktif: Obx di OrdersView otomatis render ulang
              orders.assignAll(fetched);
              isLoading.value = false;
            },
            onError: (Object e) {
              debugPrint('Orders stream error: $e');
              isLoading.value = false;
            },
          );
    } catch (_) {
      // Fallback aman untuk unit test tanpa Firebase App
      isLoading.value = false;
    }
  }

  /// Ubah tab filter pesanan aktif
  void selectTab(int index) {
    selectedTab.value = index;
  }

  /// Daftar pesanan terfilter berdasarkan tab aktif
  List<OrderModel> get filteredOrders {
    if (selectedTab.value == 0) {
      return orders;
    }
    final targetStatus = filterTabs[selectedTab.value];
    return orders
        .where(
          (order) => order.status.toLowerCase() == targetStatus.toLowerCase(),
        )
        .toList();
  }
}
