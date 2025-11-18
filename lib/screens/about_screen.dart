import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Colors.deepPurple;

    return Scaffold(
      backgroundColor: const Color(0xfff7f0ff),
      appBar: AppBar(
        backgroundColor: primary,
        title: const Text('TENTANG'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Aplikasi Visitor Counter App digunakan untuk menghitung jumlah '
              'pengunjung secara otomatis menggunakan kamera smartphone dan '
              'metode line crossing.\n\n'
              'Fitur utama:\n'
              '- Monitoring real-time dengan kamera\n'
              '- Penyimpanan jumlah pengunjung harian\n'
              '- Laporan harian dan mingguan\n'
              '- Ekspor laporan ke PDF\n\n'
              'Dikembangkan sebagai aplikasi pendukung pemantauan jumlah pengunjung.',
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
