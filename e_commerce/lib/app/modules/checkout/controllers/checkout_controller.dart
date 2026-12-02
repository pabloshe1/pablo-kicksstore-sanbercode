import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:e_commerce/app/core/theme/app_colors.dart';
import 'package:e_commerce/app/modules/cart/controllers/cart_controller.dart';
import 'package:e_commerce/app/routes/app_pages.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_commerce/app/data/models/order_model.dart';
import 'package:e_commerce/app/core/services/auth_service.dart';
/// Opsi Kurir Ekspedisi Pengiriman
class CourierOption {
  final String name;
  final String estimatedTime;
  final int cost;

  const CourierOption({
    required this.name,
    required this.estimatedTime,
    required this.cost,
  });
}

/// Controller Checkout & Pemesanan (Sesi 08: Form Handling, Shipping & Order Placement)
class CheckoutController extends GetxController {
  final CartController? _cartController;

  CheckoutController({CartController? cartController})
      : _cartController = cartController;

  CartController get cart {
    if (_cartController != null) return _cartController;
    return Get.find<CartController>();
  }

  // GlobalKey untuk validasi form pengiriman
  final formKey = GlobalKey<FormState>();

  // TextEditingController untuk form input pengiriman
  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;
  late final TextEditingController notesController;

  // Sesi 08 (Tantangan): input kode kupon di halaman checkout
  late final TextEditingController couponController;

  // State reaktif pilihan kurir (0 = JNE, 1 = SiCepat, 2 = GoSend)
  final selectedCourierIndex = 0.obs;

  // State reaktif pilihan pembayaran (0 = COD, 1 = Virtual Account, 2 = QRIS)
  final selectedPaymentMethod = 0.obs;

  // Status proses transaksi checkout
  final isLoading = false.obs;

  // Sesi 08 (Tantangan): nilai potongan kupon dan kode kupon yang sedang aktif
  final discountAmount = 0.obs;
  final appliedCouponCode = ''.obs;

  // Daftar opsi kurir ekspedisi
  final List<CourierOption> courierOptions = const [
    CourierOption(
      name: 'JNE Reguler',
      estimatedTime: '2-3 hari kerja',
      cost: 25000,
    ),
    CourierOption(
      name: 'SiCepat BEST',
      estimatedTime: '1-2 hari kerja',
      cost: 22000,
    ),
    CourierOption(
      name: 'GoSend Instant',
      estimatedTime: 'Tiba hari ini (Instant 3-4 jam)',
      cost: 35000,
    ),
  ];

  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void onInit() {
    super.onInit();
    nameController = TextEditingController();
    phoneController = TextEditingController();
    addressController = TextEditingController();
    notesController = TextEditingController();
    couponController = TextEditingController();
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    notesController.dispose();
    couponController.dispose();
    super.onClose();
  }

  // Pemilihan kurir
  void selectCourier(int index) {
    if (index >= 0 && index < courierOptions.length) {
      selectedCourierIndex.value = index;
    }
  }

  // Pemilihan metode pembayaran
  void selectPaymentMethod(int index) {
    selectedPaymentMethod.value = index;
  }

  // Validasi Nama Penerima
  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama penerima wajib diisi';
    }
    return null;
  }

  // Validasi Nomor Telepon
  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor telepon wajib diisi';
    }
    final clean = value.trim();
    final digitsOnly = RegExp(r'^[0-9+]+$');
    if (!digitsOnly.hasMatch(clean)) {
      return 'Format nomor telepon tidak valid';
    }
    if (clean.replaceAll(RegExp(r'\D'), '').length < 10) {
      return 'Nomor telepon minimal 10 digit';
    }
    return null;
  }

  // Validasi Alamat Pengiriman
  String? validateAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat pengiriman wajib diisi';
    }
    if (value.trim().length < 10) {
      return 'Alamat lengkap minimal 10 karakter';
    }
    return null;
  }

  /// Sesi 08 (Tantangan): pasang kupon diskon promo
  // PEMICU: Tombol "Gunakan Kupon" di halaman checkout ditekan.
  // ALUR: Cocokkan kode dengan daftar kupon valid; jika cocok, set discountAmount dan
  //       appliedCouponCode (state reaktif, sehingga grandTotal di ringkasan ikut berubah).
  void applyCoupon(String couponCode) {
    final code = couponCode.trim().toUpperCase();

    if (code == 'SMKBISA' || code == 'KICKS10') {
      discountAmount.value = 25000;
      appliedCouponCode.value = code;
      Get.snackbar(
        'Kupon Berhasil Dipasang! 🎉',
        'Hemat Rp 25.000 untuk pesanan sneakers impianmu.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.local_offer_rounded, color: Colors.white),
      );
    } else {
      Get.snackbar(
        'Kupon Tidak Valid',
        'Kode kupon promo tidak ditemukan atau telah kedaluwarsa.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.error_outline_rounded, color: Colors.white),
      );
    }
  }

  // Getter Finansial Rincian Biaya
  int get subtotal => cart.subtotal;
  int get tax => cart.tax;
  int get courierFee => cart.items.isEmpty ? 0 : courierOptions[selectedCourierIndex.value].cost;
  int get promoDiscount => discountAmount.value; // Sesi 08 (Tantangan): terhubung ke kupon
  int get grandTotal {
    final total = subtotal + tax + courierFee - promoDiscount;
    return total < 0 ? 0 : total;
  }

  String get formattedSubtotal => currencyFormatter.format(subtotal);
  String get formattedTax => currencyFormatter.format(tax);
  String get formattedCourierFee => currencyFormatter.format(courierFee);
  String get formattedPromoDiscount => currencyFormatter.format(promoDiscount);
  String get formattedGrandTotal => currencyFormatter.format(grandTotal);

  /// Eksekusi pemrosesan pesanan ke Cloud Firestore (Sesi 10: Real-time Cloud Transaksi)
  Future<bool> processOrder({FirebaseFirestore? firestore}) async {
    isLoading.value = true;
    try {
      final now = DateTime.now();
      final orderId =
          'ORD-${DateFormat('yyyyMMdd').format(now)}-${now.millisecondsSinceEpoch.toString().substring(7)}';

      // Identitas pengguna login dari AuthService
      String userId = 'guest-user';
      String userEmail = 'pembeli@kicksstore.com';
      if (Get.isRegistered<AuthService>()) {
        final auth = AuthService.to;
        if (auth.currentUserId.value.isNotEmpty) {
          userId = auth.currentUserId.value;
        }
        if (auth.currentUserEmail.value.isNotEmpty) {
          userEmail = auth.currentUserEmail.value;
        }
      }

      // Konversi item keranjang ke OrderItemModel
      // Selective Checkout (Sesi 11): hanya item yang dicentang yang diproses
      final itemsToCheckout = cart.selectedItems;
      if (itemsToCheckout.isEmpty) return false;

      final orderItems = itemsToCheckout.map((cartItem) {
        return OrderItemModel(
          productId: cartItem.product.id.toString(),
          name: cartItem.product.name.toString(),
          imageUrl: cartItem.product.imageUrl.toString(),
          size: int.tryParse(cartItem.selectedSize.toString()) ?? 42,
          quantity: cartItem.quantity.toInt(),
          price: cartItem.product.price.toInt(),
          totalPrice: cartItem.subtotal.toInt(),
        );
      }).toList();

      final selectedCourier = courierOptions[selectedCourierIndex.value];
      const paymentLabels = [
        'COD (Bayar di Tempat)',
        'Transfer Bank (BCA / Mandiri VA)',
        'QRIS (Gopay / OVO / ShopeePay)',
      ];
      final selectedPayment = selectedPaymentMethod.value >= 0 &&
              selectedPaymentMethod.value < paymentLabels.length
          ? paymentLabels[selectedPaymentMethod.value]
          : paymentLabels.first;

      final order = OrderModel(
        id: orderId,
        userId: userId,
        userEmail: userEmail,
        recipientName: nameController.text.trim().isNotEmpty
            ? nameController.text.trim()
            : 'Pembeli KicksStore',
        recipientPhone: phoneController.text.trim(),
        shippingAddress: addressController.text.trim(),
        courier:
            '${selectedCourier.name} (${currencyFormatter.format(selectedCourier.cost)})',
        paymentMethod: selectedPayment,
        items: orderItems,
        subtotal: subtotal,
        tax: tax,
        courierFee: courierFee,
        grandTotal: grandTotal,
        status: 'Selesai',
        createdAt: now,
      );

      // Tulis ke Firestore koleksi 'orders'. Error TIDAK ditelan: kalau gagal
      // (mis. permission-denied), keranjang tidak dikosongkan dan placeOrder
      // menampilkan pesan error. Hanya unit test (Get.testMode) yang dilewati.
      if (firestore != null || !Get.testMode) {
        final db = firestore ?? FirebaseFirestore.instance;
        await db.collection('orders').doc(orderId).set(order.toMap());
      }

      // Setelah tersimpan: kosongkan keranjang dan reset kupon (kupon hanya untuk satu pesanan)
      // Hanya item yang di-checkout dihapus; item yang tidak dicentang tetap aman di keranjang
      await cart.removeSelectedItemsAsync();
      discountAmount.value = 0;
      appliedCouponCode.value = '';
      couponController.clear();
      return true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Pemicu dari tombol UI "Bayar Sekarang"
  Future<void> placeOrder() async {
    if (formKey.currentState != null && !formKey.currentState!.validate()) {
      Get.snackbar(
        'Data Belum Lengkap',
        'Silakan lengkapi formulir pengiriman sebelum melanjutkan.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }

    if (cart.selectedItems.isEmpty) {
      Get.snackbar(
        'Belum Ada Item Dipilih',
        'Centang minimal satu sepatu di keranjang untuk checkout.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }

    try {
      final success = await processOrder();
      if (!success) return;

      if (!Get.testMode && Get.overlayContext != null) {
        Get.snackbar(
          'Pesanan Berhasil Disimpan 🎉',
          'Sneakers impianmu berhasil dipesan dan tersimpan ke Cloud Firestore!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 4),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
      }

      // Alihkan ke halaman Pesanan untuk melihat riwayat real-time
      Get.offAllNamed(Routes.ORDERS);
    } catch (e) {
      final msg = e.toString().contains('permission-denied')
          ? 'Firestore menolak akses. Cek tab Rules di Firebase Console (test mode / allow read, write: if true).'
          : 'Pesanan belum tersimpan, keranjang tetap utuh. Coba lagi.';
      if (!Get.testMode && Get.overlayContext != null) {
        Get.snackbar(
          'Gagal Menyimpan Pesanan',
          msg,
          snackPosition: SnackPosition.TOP,
          backgroundColor: AppColors.error,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 6),
        );
      }
    }
  }


}
