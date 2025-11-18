import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  /// Stream data kunjungan hari ini dari Firestore
  Stream<QuerySnapshot<Map<String, dynamic>>> _todayVisitsStream() {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    return FirebaseFirestore.instance
        .collection('visits')
        .where('date', isEqualTo: todayStr)
        .where('direction', isEqualTo: 'in')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFF5B2ECC); // ungu ala mockup
    final accent = const Color(0xFFFECE2F); // kuning aksen

    return Scaffold(
      backgroundColor: const Color(0xfff5f1ff),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue,
        title: const Text(
          'VISITOR COUNTER APP',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: Colors.white
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title + subtitle (DASHBOARD)
              Text(
                'DASHBOARD',
                style: TextStyle(
                  color: primary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Monitoring kunjungan secara real-time',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 16),

              // 👉 Semua bagian yang butuh data pengunjung dibungkus StreamBuilder
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _todayVisitsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Column(
                      children: const [
                        Center(child: CircularProgressIndicator()),
                        SizedBox(height: 24),
                      ],
                    );
                  }

                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Error Firebase:\n${snapshot.error}',
                            style: const TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final int totalToday = docs.length;

                  // Hitung jumlah per jam
                  final Map<int, int> hourCounts = {};
                  for (final doc in docs) {
                    final ts = doc.data()['timestamp'];
                    if (ts is Timestamp) {
                      final dt = ts.toDate();
                      final h = dt.hour;
                      hourCounts[h] = (hourCounts[h] ?? 0) + 1;
                    }
                  }

                  final hours = hourCounts.keys.toList()..sort();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kartu utama: Anda pengunjung ke-X (dari Firestore)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [primary, const Color(0xFF7E4BFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withOpacity(0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'MONITORING Real-Time',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Anda Pengunjung Ke-$totalToday',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Data dihitung otomatis dari kamera pintu masuk.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: Colors.black87,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(50),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(context, '/monitoring');
                                },
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 18),
                                label: const Text(
                                  'Mulai Monitoring',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Dua menu utama: Monitoring & Laporan
                      Row(
                        children: [
                          Expanded(
                            child: _DashboardMenuCard(
                              icon: Icons.camera_alt_rounded,
                              title: 'Monitoring\nReal-Time',
                              color: primary,
                              onTap: () =>
                                  Navigator.pushNamed(context, '/monitoring'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DashboardMenuCard(
                              icon: Icons.bar_chart_rounded,
                              title: 'Laporan\nPengunjung',
                              color: Colors.teal,
                              onTap: () =>
                                  Navigator.pushNamed(context, '/report'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Riwayat singkat (jam-jaman) dari Firestore
                      Card
                        (
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 2,
                        child: Padding(
                          padding:
                          const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Riwayat Kunjungan Hari Ini',
                                style: TextStyle(
                                  color: primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Divider(height: 1),
                              const SizedBox(height: 6),

                              if (hours.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'Belum ada data kunjungan hari ini.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                )
                              else
                                ...hours.map((h) {
                                  final start =
                                  h.toString().padLeft(2, '0');
                                  final end =
                                  ((h + 1) % 24).toString().padLeft(2, '0');
                                  final labelJam =
                                      '$start.00 - $end.00';
                                  final total =
                                      hourCounts[h] ?? 0;
                                  return _HistoryRow(
                                    jam: labelJam,
                                    total: '$total Orang',
                                  );
                                }).toList(),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),

              // Tombol ekspor data (harian & mingguan)
              Text(
                'Ekspor Laporan',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                        const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                      },
                      icon: Icon(Icons.picture_as_pdf_rounded,
                          color: primary),
                      label: const Text(
                        'Ekspor Hari Ini',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                        const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                      },
                      icon: Icon(Icons.picture_as_pdf_outlined,
                          color: primary),
                      label: const Text(
                        'Ekspor Minggu Ini',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Menu lain: Pengaturan Kamera, Tentang Aplikasi, Logout
              const Divider(height: 24),
              Text(
                'Menu Lainnya',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              ListTile(
                dense: true,
                leading: const Icon(Icons.settings),
                title: const Text('Pengaturan Kamera'),
                onTap: () =>
                    Navigator.pushNamed(context, '/settings'),
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.info_outline),
                title: const Text('Tentang Aplikasi'),
                onTap: () =>
                    Navigator.pushNamed(context, '/about'),
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  Navigator.pushReplacementNamed(context, '/login');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardMenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _DashboardMenuCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding:
          const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris riwayat jam-jaman
class _HistoryRow extends StatelessWidget {
  final String jam;
  final String total;

  const _HistoryRow({
    required this.jam,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
      const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              jam,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              total,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
