import 'package:flutter/material.dart';

class MessagePage extends StatelessWidget {
  const MessagePage({super.key});

  @override
  Widget build(BuildContext context) {
    const String pesanKesan = '''
Aplikasi ini dikembangkan sebagai bagian dari tugas akhir mata kuliah Teknologi dan Pemrograman Mobile.

Saya merasa sangat terbantu karena melalui proyek ini saya dapat mempelajari langsung bagaimana membangun aplikasi mobile secara menyeluruh, mulai dari autentikasi, pengelolaan data kendaraan, hingga penggunaan UI modern dan integrasi API.

Terima kasih kepada dosen pengampu atas bimbingan dan ilmu yang diberikan.
    ''';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 84,
              width: double.infinity,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF16212C),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Pesan dan Kesan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF16212C),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: TextField(
                controller: TextEditingController(text: pesanKesan),
                readOnly: true,
                maxLines: null,
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
