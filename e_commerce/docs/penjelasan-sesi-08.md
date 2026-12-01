# Penjelasan Tantangan Sesi 08: Kupon Diskon

## Alur fitur

Saat tombol "Gunakan Kupon" ditekan, method `applyCoupon()` di `CheckoutController` (`lib/app/modules/checkout/controllers/checkout_controller.dart`) berjalan:

1. Input dibersihkan dengan `trim()` dan `toUpperCase()`, jadi `smkbisa` dan ` SMKBISA ` dianggap sama.
2. Kode dicocokkan dengan kupon yang valid (`SMKBISA` atau `KICKS10`).
3. Kalau cocok, `discountAmount` diisi 25.000, kodenya disimpan di `appliedCouponCode`, dan snackbar hijau "Kupon Berhasil Dipasang!" muncul.
4. Kalau tidak cocok, snackbar merah "Kupon Tidak Valid" muncul dan total tidak berubah.

## Kenapa UI ikut berubah otomatis

- `discountAmount` dan `appliedCouponCode` bertipe `.obs` (reactive state GetX).
- Getter `grandTotal` menghitung `subtotal + pajak + ongkir - diskon`, lalu dibatasi minimal 0 supaya tagihan tidak pernah negatif.
- Ringkasan pembayaran di `checkout_view.dart` dibungkus `Obx` dan membaca `discountAmount.value`. Begitu nilainya berubah, GetX membangun ulang ringkasan itu: baris diskon hijau muncul dan total tagihan turun, tanpa `setState`.
- `grandTotal` sendiri hanya getter biasa. Reaktivitasnya muncul karena getter itu membaca variabel `.obs` di dalam `Obx`.
- Tanpa `.obs`, nilai diskon memang berubah, tapi tidak ada yang memberi tahu UI, sehingga total di layar tetap lama sampai halaman dibangun ulang.

## Setelah pesanan dibayar

`processOrder()` mengosongkan keranjang (Hive `cart_box`), lalu me-reset `discountAmount` ke 0 dan `appliedCouponCode` ke kosong, karena kupon hanya berlaku untuk satu pesanan.

## Cara menguji

1. Tambah sepatu ke keranjang, lalu buka Checkout (login dulu kalau diminta).
2. Masukkan `SMKBISA`, lalu tekan "Gunakan Kupon". Baris "- Rp 25.000" muncul dan total turun.
3. Masukkan kode asal-asalan. Snackbar merah muncul dan total tidak berubah.
4. Isi form lalu bayar. Keranjang kosong dan kupon ter-reset.
