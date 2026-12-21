/// Target = 30 ml x berat badan, dibulatkan ke atas ke kelipatan 50 ml.
int targetAir(double berat) => ((berat * 30 - 0.000001) / 50).ceil() * 50;

/// Pakai konstruktor DateTime agar aman dari pergantian bulan dan DST.
DateTime mundur(DateTime d, int n) => DateTime(d.year, d.month, d.day - n);

String kunci(DateTime d) =>
    '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

/// Dihitung mundur dari kemarin. Hari ini hanya menambah jika sudah tercapai.
int hitungStreak(bool Function(DateTime) tercapai, DateTime hariIni) {
  var streak = tercapai(hariIni) ? 1 : 0;
  for (var i = 1; tercapai(mundur(hariIni, i)); i++) {
    streak++;
  }
  return streak;
}
