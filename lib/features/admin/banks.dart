import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola bank dan produk KPR-nya. Perubahan di sini langsung mengubah
/// rekomendasi produk di sisi nasabah.
class AdminBanksPage extends StatelessWidget {
  const AdminBanksPage({super.key});

  Future<void> _hapusBank(BuildContext context, Bank bank) async {
    final yakin = await confirm(
      context,
      title: 'Hapus bank?',
      message:
          '${bank.nama} beserta ${bank.produk.length} produknya akan dihapus.',
      confirmLabel: 'Hapus',
    );
    if (yakin) store.deleteBank(bank.id);
  }

  Future<void> _hapusProduk(
    BuildContext context,
    Bank bank,
    BankProduct produk,
  ) async {
    final yakin = await confirm(
      context,
      title: 'Hapus produk?',
      message: '"${produk.nama}" dari ${bank.nama} akan dihapus.',
      confirmLabel: 'Hapus',
    );
    if (yakin) store.deleteProduct(bank.id, produk.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SectionTitle(
          'Daftar bank',
          action: 'Tambah bank',
          onAction: () =>
              showSheet<void>(context, (_) => const _BankSheet(null)),
        ),
        const SampleDataNote(
          'Bank dan produk di bawah masih data contoh. Tambah, ubah, atau hapus sesuai kebutuhan.',
        ),
        const SizedBox(height: 8),
        if (store.banks.isEmpty)
          const CardX(
            child: EmptyNote(
              'Belum ada bank.',
              padding: EdgeInsets.symmetric(vertical: 20),
            ),
          )
        else
          for (final b in store.banks)
            _BankCard(
              b,
              onUbah: () => showSheet<void>(context, (_) => _BankSheet(b)),
              onHapus: () => _hapusBank(context, b),
              onTambahProduk: () =>
                  showSheet<void>(context, (_) => _ProdukSheet(b, null)),
              onUbahProduk: (p) =>
                  showSheet<void>(context, (_) => _ProdukSheet(b, p)),
              onHapusProduk: (p) => _hapusProduk(context, b, p),
            ),
      ],
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard(
    this.bank, {
    required this.onUbah,
    required this.onHapus,
    required this.onTambahProduk,
    required this.onUbahProduk,
    required this.onHapusProduk,
  });

  final Bank bank;
  final VoidCallback onUbah;
  final VoidCallback onHapus;
  final VoidCallback onTambahProduk;
  final ValueChanged<BankProduct> onUbahProduk;
  final ValueChanged<BankProduct> onHapusProduk;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Ek.surface,
        borderRadius: BorderRadius.circular(Ek.radius),
        border: Border.all(color: Ek.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: IconBadge(
                  icon: Icons.account_balance_outlined,
                  color: Ek.pink,
                  bg: Ek.bg,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bank.nama,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      bank.alamat,
                      style: const TextStyle(fontSize: 11, color: Ek.ink2),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ubah bank',
                onPressed: onUbah,
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
              IconButton(
                tooltip: 'Hapus bank',
                onPressed: onHapus,
                color: Ek.bad,
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(),
          ),
          if (bank.produk.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Belum ada produk.',
                style: TextStyle(fontSize: 12.5, color: Ek.ink2),
              ),
            )
          else
            for (final p in bank.produk)
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nama,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'fix ${pctID(p.bunga, 2)}%, tenor maksimal ${p.tenorMax} thn',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Ek.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah produk',
                    onPressed: () => onUbahProduk(p),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                  ),
                  IconButton(
                    tooltip: 'Hapus produk',
                    onPressed: () => onHapusProduk(p),
                    color: Ek.bad,
                    icon: const Icon(Icons.delete_outline, size: 16),
                  ),
                ],
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionPill(
                'Tambah produk',
                icon: Icons.add,
                outlined: true,
                onTap: onTambahProduk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BankSheet extends StatefulWidget {
  const _BankSheet(this.bank);

  /// Null berarti bank baru.
  final Bank? bank;

  @override
  State<_BankSheet> createState() => _BankSheetState();
}

class _BankSheetState extends State<_BankSheet> {
  late final _nama = TextEditingController(text: widget.bank?.nama ?? '');
  late final _alamat = TextEditingController(text: widget.bank?.alamat ?? '');
  String? _errNama;

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    super.dispose();
  }

  void _simpan() {
    final nama = _nama.text.trim();
    if (nama.isEmpty) {
      setState(() => _errNama = 'Nama bank wajib diisi.');
      return;
    }
    final bank = widget.bank;
    if (bank == null) {
      store.addBank(nama: nama, alamat: _alamat.text);
    } else {
      store.updateBank(bank.id, nama: nama, alamat: _alamat.text);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: widget.bank == null ? 'Tambah bank' : 'Ubah bank',
      children: [
        LabeledField(
          label: 'Nama bank',
          controller: _nama,
          hint: 'contoh: Bank BJB',
          error: _errNama,
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Kantor pusat',
          controller: _alamat,
          hint: 'contoh: Bandung',
        ),
        const SizedBox(height: 18),
        BigButton('Simpan', onTap: _simpan),
      ],
    );
  }
}

class _ProdukSheet extends StatefulWidget {
  const _ProdukSheet(this.bank, this.produk);

  final Bank bank;

  /// Null berarti produk baru.
  final BankProduct? produk;

  @override
  State<_ProdukSheet> createState() => _ProdukSheetState();
}

class _ProdukSheetState extends State<_ProdukSheet> {
  late final _nama = TextEditingController(text: widget.produk?.nama ?? '');
  late final _bunga = TextEditingController(
    text: widget.produk == null ? '' : pctID(widget.produk!.bunga, 2),
  );
  late final _tenor = TextEditingController(
    text: widget.produk?.tenorMax.toString() ?? '',
  );
  String? _errNama;
  String? _errBunga;
  String? _errTenor;

  @override
  void dispose() {
    for (final c in [_nama, _bunga, _tenor]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    final bunga = double.tryParse(_bunga.text.trim().replaceAll(',', '.'));
    final tenor = int.tryParse(hanyaAngka(_tenor.text));
    final namaKosong = _nama.text.trim().isEmpty;
    setState(() {
      _errNama = namaKosong ? 'Nama produk wajib diisi.' : null;
      _errBunga = bunga == null || bunga <= 0
          ? 'Isi bunga, misalnya 8,5'
          : null;
      _errTenor = tenor == null || tenor <= 0 ? 'Isi tenor dalam tahun.' : null;
    });
    if (namaKosong ||
        bunga == null ||
        bunga <= 0 ||
        tenor == null ||
        tenor <= 0) {
      return;
    }
    store.saveProduct(
      widget.bank.id,
      productId: widget.produk?.id,
      nama: _nama.text,
      bunga: bunga,
      tenorMax: tenor,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: widget.produk == null
          ? 'Tambah produk ${widget.bank.nama}'
          : 'Ubah produk',
      children: [
        LabeledField(
          label: 'Nama produk',
          controller: _nama,
          hint: 'contoh: KPR Fix 3 Tahun',
          error: _errNama,
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Bunga fixed per tahun (%)',
          controller: _bunga,
          hint: '8,5',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          error: _errBunga,
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Tenor maksimal (tahun)',
          controller: _tenor,
          hint: '20',
          keyboard: TextInputType.number,
          error: _errTenor,
        ),
        const SizedBox(height: 18),
        BigButton('Simpan', onTap: _simpan),
      ],
    );
  }
}
