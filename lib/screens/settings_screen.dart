import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _mode = 'single';

  @override
  Widget build(BuildContext context) {
    final primary = Colors.deepPurple;

    return Scaffold(
      backgroundColor: const Color(0xfff7f0ff),
      appBar: AppBar(
        backgroundColor: primary,
        title: const Text('PENGATURAN'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode Deteksi',
                  style: TextStyle(
                    color: primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                RadioListTile<String>(
                  title: const Text('Single Line (1 garis)'),
                  value: 'single',
                  groupValue: _mode,
                  onChanged: (v) {
                    setState(() => _mode = v!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Dual Line (masuk & keluar)'),
                  value: 'dual',
                  groupValue: _mode,
                  onChanged: (v) {
                    setState(() => _mode = v!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Area / Zona'),
                  value: 'area',
                  groupValue: _mode,
                  onChanged: (v) {
                    setState(() => _mode = v!);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
