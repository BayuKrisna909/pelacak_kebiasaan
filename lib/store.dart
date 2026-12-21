import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logic.dart';

class Kebiasaan {
  Kebiasaan(this.nama, [Set<String>? selesai]) : selesai = selesai ?? {};
  final String nama;
  final Set<String> selesai;
}

class Store extends ChangeNotifier {
  late SharedPreferences _prefs;
  String nama = '';
  double? berat;
  Map<String, List<int>> air = {}; // tanggal -> daftar minum (ml)
  Map<String, int> target = {}; // target disimpan per hari
  List<Kebiasaan> kebiasaan = [];

  Future<void> muat() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString('data');
    if (raw == null) return;
    final j = jsonDecode(raw);
    nama = j['nama'];
    berat = (j['berat'] as num?)?.toDouble();
    air = (j['air'] as Map)
        .map((k, v) => MapEntry(k as String, List<int>.from(v)));
    target = Map<String, int>.from(j['target']);
    kebiasaan = [
      for (final k in j['kebiasaan'])
        Kebiasaan(k['nama'], Set<String>.from(k['selesai']))
    ];
  }

  void _simpan() {
    _prefs.setString(
        'data',
        jsonEncode({
          'nama': nama,
          'berat': berat,
          'air': air,
          'target': target,
          'kebiasaan': [
            for (final k in kebiasaan)
              {'nama': k.nama, 'selesai': k.selesai.toList()}
          ],
        }));
    notifyListeners();
  }

  int get targetHariIni => targetAir(berat ?? 0);
  int total(DateTime d) => (air[kunci(d)] ?? []).fold(0, (a, b) => a + b);

  bool airTercapai(DateTime d) {
    final t = target[kunci(d)];
    return t != null && total(d) >= t;
  }

  void simpanProfil(String n, double b) {
    nama = n;
    berat = b;
    final k = kunci(DateTime.now());
    if (air.containsKey(k)) target[k] = targetAir(b);
    _simpan();
  }

  void minum(int ml) {
    final k = kunci(DateTime.now());
    air.putIfAbsent(k, () => []).add(ml);
    target[k] = targetHariIni;
    _simpan();
  }

  void batalMinum() {
    final list = air[kunci(DateTime.now())];
    if (list == null || list.isEmpty) return;
    list.removeLast();
    _simpan();
  }

  void tambah(String n) {
    kebiasaan.add(Kebiasaan(n));
    _simpan();
  }

  void hapus(Kebiasaan k) {
    kebiasaan.remove(k);
    _simpan();
  }

  void centang(Kebiasaan k) {
    final hari = kunci(DateTime.now());
    if (!k.selesai.remove(hari)) k.selesai.add(hari);
    _simpan();
  }
}
