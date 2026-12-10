// Model item dalam keranjang belanja Kasir Apotek
import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({required this.produk, this.kuantiti = 1});

  // Harga satuan setelah diskon
  double get hargaSatuanFinal =>
      produk.hargaJual * (1 - produk.diskonPersen / 100);

  // Subtotal per item (harga setelah diskon * jumlah beli)
  double get subtotal => hargaSatuanFinal * kuantiti;

  // Menambah kuantiti, maksimal sebatas sisa stok
  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  // Mengurangi kuantiti (minimal 1)
  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}
