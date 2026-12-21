import 'package:flutter/material.dart';
import 'logic.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  await store.muat();
  runApp(MaterialApp(
    title: 'Pelacak Kebiasaan Sehat',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF006D77)),
    home: Beranda(store),
  ));
}

class Beranda extends StatefulWidget {
  const Beranda(this.store, {super.key});
  final Store store;
  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> with WidgetsBindingObserver {
  late int tab = widget.store.berat == null ? 2 : 0;
  Store get s => widget.store;
  late final namaC = TextEditingController(text: s.nama);
  late final beratC = TextEditingController(text: s.berat?.toString() ?? '');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    namaC.dispose();
    beratC.dispose();
    super.dispose();
  }

  // Segarkan tampilan jika app dibuka lagi di hari berikutnya.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: Text(['Hari ini', 'Riwayat', 'Profil'][tab])),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [hariIni, riwayat, profil][tab](),
          ),
          floatingActionButton: tab == 0
              ? FloatingActionButton.extended(
                  onPressed: tambahKebiasaan,
                  icon: const Icon(Icons.add),
                  label: const Text('Kebiasaan'))
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.today), label: 'Hari ini'),
              NavigationDestination(
                  icon: Icon(Icons.calendar_month), label: 'Riwayat'),
              NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
            ],
          ),
        ),
      );

  List<Widget> hariIni() {
    if (s.berat == null) {
      return [const Text('Isi berat badan di tab Profil untuk mulai.')];
    }
    final now = DateTime.now();
    final total = s.total(now);
    final target = s.targetHariIni;
    final beres = (total >= target ? 1 : 0) +
        s.kebiasaan.where((k) => k.selesai.contains(kunci(now))).length;
    final semua = s.kebiasaan.length + 1;
    return [
      Text('$beres dari $semua kebiasaan selesai'),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: beres / semua, minHeight: 8),
      const SizedBox(height: 24),
      Center(
        child: SizedBox(
          width: 180,
          height: 180,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
              value: (total / target).clamp(0, 1).toDouble(),
              strokeWidth: 16,
              backgroundColor: Colors.black12,
            ),
            Center(
                child: Text('$total\ndari $target ml',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge)),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
        for (final ml in [250, 500])
          FilledButton(onPressed: () => s.minum(ml), child: Text('+$ml ml')),
        OutlinedButton(
            onPressed: jumlahLain, child: const Text('Jumlah lain')),
        TextButton(
            onPressed: total > 0 ? s.batalMinum : null,
            child: const Text('Batalkan terakhir')),
      ]),
      const Divider(height: 32),
      if (s.kebiasaan.isEmpty)
        const Text('Belum ada kebiasaan lain. Tambahkan, misalnya olahraga.'),
      for (final k in s.kebiasaan)
        CheckboxListTile(
          title: Text(k.nama),
          value: k.selesai.contains(kunci(now)),
          onChanged: (_) => s.centang(k),
          secondary: IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => konfirmasiHapus(k)),
        ),
      const SizedBox(height: 80),
    ];
  }

  List<Widget> riwayat() => [
        const Text('30 hari terakhir. Kotak paling kanan bawah adalah hari ini.'),
        baris('Minum air', s.airTercapai),
        for (final k in s.kebiasaan)
          baris(k.nama, (d) => k.selesai.contains(kunci(d))),
      ];

  Widget baris(String judul, bool Function(DateTime) tercapai) {
    final now = DateTime.now();
    final warna = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$judul: streak ${hitungStreak(tercapai, now)} hari',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (var i = 29; i >= 0; i--)
            Tooltip(
              message: judul == 'Minum air'
                  ? '${kunci(mundur(now, i))}: ${s.total(mundur(now, i))} ml'
                  : kunci(mundur(now, i)),
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tercapai(mundur(now, i)) ? warna : Colors.black12,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('${mundur(now, i).day}',
                    style: TextStyle(
                        fontSize: 11,
                        color: tercapai(mundur(now, i))
                            ? Colors.white
                            : Colors.black87)),
              ),
            ),
        ]),
      ]),
    );
  }

  List<Widget> profil() => [
        TextField(
            controller: namaC,
            decoration: const InputDecoration(labelText: 'Nama')),
        TextField(
            controller: beratC,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'Berat badan', suffixText: 'kg')),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            final b = double.tryParse(beratC.text.replaceAll(',', '.'));
            if (b == null || b < 1 || b > 500) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Isi berat antara 1 dan 500 kg.')));
              return;
            }
            s.simpanProfil(namaC.text.trim(), b);
            setState(() => tab = 0);
          },
          child: const Text('Simpan profil'),
        ),
        if (s.berat != null)
          Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('Target minum harian: ${s.targetHariIni} ml')),
      ];

  Future<String?> tanya(String judul, TextInputType tipe) {
    var isi = '';
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(judul),
        content: TextField(
            autofocus: true, keyboardType: tipe, onChanged: (v) => isi = v),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, isi.trim()),
              child: const Text('Tambah')),
        ],
      ),
    );
  }

  Future<void> jumlahLain() async {
    final ml =
        int.tryParse(await tanya('Jumlah air (ml)', TextInputType.number) ?? '');
    if (ml != null && ml > 0 && ml <= 5000) s.minum(ml);
  }

  Future<void> tambahKebiasaan() async {
    final n = await tanya('Kebiasaan baru', TextInputType.text);
    if (n != null && n.isNotEmpty) s.tambah(n);
  }

  Future<void> konfirmasiHapus(Kebiasaan k) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Hapus "${k.nama}" beserta riwayatnya?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ya == true) s.hapus(k);
  }
}
