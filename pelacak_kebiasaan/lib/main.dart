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
    theme: tema(),
    home: Beranda(store),
  ));
}

const biru = Color(0xFF0B6E99);
const tinta = Color(0xFF12344D);
const latar = Color(0xFFEEF6F9);

ThemeData tema() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: biru, primary: biru),
      scaffoldBackgroundColor: latar,
      appBarTheme: const AppBarTheme(
          backgroundColor: latar,
          foregroundColor: tinta,
          titleTextStyle: TextStyle(
              color: tinta, fontSize: 26, fontWeight: FontWeight.w800)),
      cardTheme: const CardThemeData(
          color: Colors.white, elevation: 0, margin: EdgeInsets.only(top: 12)),
      inputDecorationTheme: const InputDecorationTheme(
          filled: true, fillColor: Colors.white, border: OutlineInputBorder()),
    );

Widget kartu(Widget isi) =>
    Card(child: Padding(padding: const EdgeInsets.all(16), child: isi));

const warnaKartu = [
  Color(0xFF7B4FD6),
  Color(0xFF1E9E6A),
  Color(0xFFE0527A),
  Color(0xFF2F6FE0),
];

/// Gambar api; abu-abu jika streak masih 0.
Widget api(int streak) => Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.local_fire_department,
          size: 44,
          color: streak > 0 ? const Color(0xFFFF6B1A) : Colors.grey),
      Text('$streak hari',
          style: const TextStyle(color: tinta, fontWeight: FontWeight.w800)),
    ]);

/// Gelas yang airnya naik sesuai progres minum.
Widget gelas(int total, int target) {
  final isi = (total / target).clamp(0.0, 1.0).toDouble();
  return Container(
    width: 160,
    height: 210,
    clipBehavior: Clip.antiAlias,
    foregroundDecoration: BoxDecoration(
        border: Border.all(color: tinta, width: 4),
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(44))),
    decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(44))),
    child: Stack(alignment: Alignment.bottomCenter, children: [
      AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          width: 160,
          height: 210 * isi,
          color: const Color(0xFF7FD0EA)),
      Center(
          child: Text('${(total * 100 / target).floor()}%',
              style: const TextStyle(
                  color: tinta, fontSize: 40, fontWeight: FontWeight.w800))),
    ]),
  );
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
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [hariIni, riwayat, profil][tab](),
              ),
            ),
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
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF2F6FE0), Color(0xFF12B5B0)]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(children: [
          const Icon(Icons.water_drop, size: 56, color: Colors.white),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
                '${s.nama.isEmpty ? 'Halo!' : 'Halo, ${s.nama}!'}\nAyo minum air hari ini.',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      Card(
        color: const Color(0xFFFFF1DC),
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: api(hitungStreak(s.airTercapai, now)),
          title: const Text('Streak minum air'),
          subtitle: const Text('Capai target tiap hari agar api tetap menyala.'),
        ),
      ),
      kartu(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('$beres dari $semua kebiasaan selesai'),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: beres / semua,
            minHeight: 10,
            borderRadius: BorderRadius.circular(8)),
      ])),
      const SizedBox(height: 24),
      Center(child: gelas(total, target)),
      const SizedBox(height: 12),
      Text('$total dari $target ml',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
        for (final ml in [250, 500])
          FilledButton(onPressed: () => s.minum(ml), child: Text('+$ml ml')),
        OutlinedButton(
            onPressed: jumlahLain, child: const Text('Jumlah lain')),
        TextButton(
            onPressed: total > 0 ? s.batalMinum : null,
            child: const Text('Batalkan terakhir')),
      ]),
      const SizedBox(height: 16),
      if (s.kebiasaan.isEmpty)
        const Text('Belum ada kebiasaan lain. Tambahkan, misalnya olahraga.'),
      for (final k in s.kebiasaan)
        Card(
          color: Color.lerp(Colors.white,
              warnaKartu[s.kebiasaan.indexOf(k) % warnaKartu.length], 0.15),
          child: CheckboxListTile(
            activeColor:
                warnaKartu[s.kebiasaan.indexOf(k) % warnaKartu.length],
            title: Text(k.nama,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Row(children: [
              const Icon(Icons.local_fire_department,
                  color: Color(0xFFFF6B1A)),
              Text(
                  'Streak ${hitungStreak((d) => k.selesai.contains(kunci(d)), now)} hari'),
            ]),
            value: k.selesai.contains(kunci(now)),
            onChanged: (_) => s.centang(k),
            secondary: IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => konfirmasiHapus(k)),
          ),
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
    return kartu(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(judul, style: Theme.of(context).textTheme.titleLarge),
          api(hitungStreak(tercapai, now)),
        ]),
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
                  color: tercapai(mundur(now, i))
                      ? const Color(0xFFFF6B1A)
                      : Colors.black12,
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
