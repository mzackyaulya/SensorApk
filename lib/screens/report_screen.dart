import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final Color primary = Colors.deepPurple;

  /// Tanggal yang sedang dilihat laporannya (default: hari ini)
  DateTime _selectedDate = DateTime.now();

  String get _selectedDateStr {
    final d = _selectedDate;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Stream kunjungan di tanggal terpilih
  Stream<QuerySnapshot<Map<String, dynamic>>> _visitsStream() {
    return FirebaseFirestore.instance
        .collection('visits')
        .where('date', isEqualTo: _selectedDateStr)
        .where('direction', isEqualTo: 'in')
        .orderBy('timestamp')
        .snapshots();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff7f0ff),
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: const Text(
            'LAPORAN KUNJUNGAN',
          style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: Colors.white
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // PILIH TANGGAL
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: primary.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.date_range, color: primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tanggal: ${_selectedDate.day.toString().padLeft(2, '0')}-'
                                  '${_selectedDate.month.toString().padLeft(2, '0')}-'
                                  '${_selectedDate.year}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // === STREAM DATA DARI FIRESTORE ===
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _visitsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error mengambil data:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  // Hitung total + per jam
                  final int totalToday = docs.length;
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

                  if (docs.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TotalCard(total: totalToday, primary: primary),
                        const SizedBox(height: 16),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Belum ada kunjungan pada tanggal ini.',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Kartu total
                      _TotalCard(total: totalToday, primary: primary),
                      const SizedBox(height: 12),

                      // 🔹 CHART DI SINI
                      SizedBox(
                        height: 220,
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _VisitsBarChart(
                              hourCounts: hourCounts,
                              primary: primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Riwayat per Jam',
                          style: TextStyle(
                            color: primary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // LIST PER JAM
                      Expanded(
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListView.separated(
                            itemCount: hours.length,
                            separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final h = hours[index];
                              final start =
                              h.toString().padLeft(2, '0');
                              final end =
                              ((h + 1) % 24).toString().padLeft(2, '0');
                              final range = '$start.00 - $end.00';
                              final total = hourCounts[h] ?? 0;

                              return ListTile(
                                title: Text(range),
                                trailing: Text(
                                  '$total Orang',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Tombol ekspor
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () {
                      // TODO: export harian pakai _selectedDate
                    },
                    child: const Text(
                      'Ekspor Data\nHari Ini',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () {
                      // TODO: export mingguan
                    },
                    child: Text(
                      'Ekspor Data Minggu Ini',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final int total;
  final Color primary;

  const _TotalCard({
    required this.total,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: primary.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: primary,
              child: const Icon(Icons.people_alt_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Total kunjungan pada hari ini:',
                style: TextStyle(fontSize: 13),
              ),
            ),
            Text(
              '$total Orang',
              style: TextStyle(
                color: primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget chart bar kunjungan per jam
class _VisitsBarChart extends StatelessWidget {
  final Map<int, int> hourCounts;
  final Color primary;

  const _VisitsBarChart({
    required this.hourCounts,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    if (hourCounts.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada data untuk ditampilkan.',
          style: TextStyle(fontSize: 12),
        ),
      );
    }

    final hours = hourCounts.keys.toList()..sort();
    final maxY =
    (hourCounts.values.isEmpty ? 0 : hourCounts.values.reduce((a, b) => a > b ? a : b)).toDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY == 0 ? 1 : maxY + 1,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= hours.length) {
                  return const SizedBox.shrink();
                }
                final h = hours[idx];
                return Text(
                  h.toString().padLeft(2, '0'),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        barGroups: List.generate(hours.length, (i) {
          final h = hours[i];
          final count = (hourCounts[h] ?? 0).toDouble();
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: count,
                width: 12,
                borderRadius: BorderRadius.circular(4),
                color: primary,
              ),
            ],
          );
        }),
      ),
    );
  }
}
