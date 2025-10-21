import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scanner Acte',
      theme: ThemeData(
        fontFamily: 'Amiri',
        primarySwatch: Colors.teal,
      ),
      home: QRScannerPage(),
    );
  }
}

class QRScannerPage extends StatefulWidget {
  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  String? _scanResult;
  bool _isScanning = true;
  bool _showRetryButton = false;
  bool _isFetching = false;

  String extractId(String scannedText) {
    try {
      final uri = Uri.tryParse(scannedText.trim());
      if (uri != null && uri.pathSegments.isNotEmpty) {
        return uri.pathSegments.last;
      }
    } catch (_) {}
    return scannedText.trim();
  }

  Future<void> fetchDataById(String id) async {
    final apiUrl = "http://192.168.1.6:8080/api/actes/$id";

    setState(() {
      _isFetching = true;
    });

    try {
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailPage(data: data)),
        );
      } else if (response.statusCode == 404) {
        showSnack("❌ Acte non trouvé pour cet ID.");
      } else {
        showSnack("⚠️ Erreur API : ${response.statusCode}");
      }
    } catch (e) {
      showSnack("🌐 Erreur réseau : $e");
    } finally {
      setState(() {
        _isScanning = false;
        _isFetching = false;
        _showRetryButton = true;
      });
    }
  }

  void showSnack(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _handleScan(String? rawCode) async {
    if (!_isScanning || rawCode == null || _isFetching) return;

    final id = extractId(rawCode);
    setState(() {
      _scanResult = id;
      _isScanning = false;
    });

    await fetchDataById(id);
  }

  void _resetScanner() {
    setState(() {
      _scanResult = null;
      _isScanning = true;
      _showRetryButton = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.teal.shade100, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Column(
                  children: [
                    Text(
                      "📷 Scannez le QR Code de l'acte",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade900,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Placez le QR code dans la zone de scan",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.teal.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 300,
                        height: 300,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal, width: 4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: _isScanning
                            ? MobileScanner(
                          onDetect: (barcodeCapture) {
                            final barcodes = barcodeCapture.barcodes;
                            if (barcodes.isNotEmpty) {
                              _handleScan(barcodes.first.rawValue);
                            }
                          },
                        )
                            : Center(
                          child: Icon(
                            Icons.qr_code,
                            size: 120,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ),
                    if (_isScanning)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: AnimatedContainer(
                          duration: Duration(seconds: 2),
                          height: 4,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.teal.shade300, Colors.teal.shade700],
                              stops: [0.1, 0.9],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "🔍 ID scanné : ${_scanResult ?? "Aucun"}",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 24),
                      if (_showRetryButton)
                        FloatingActionButton.extended(
                          onPressed: _resetScanner,
                          icon: Icon(Icons.refresh),
                          label: Text("Scanner à nouveau"),
                          backgroundColor: Colors.teal,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  final Map<String, dynamic> data;

  const DetailPage({Key? key, required this.data}) : super(key: key);

  Widget buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: RichText(
        textAlign: TextAlign.right,
        text: TextSpan(
          style: TextStyle(
            fontSize: 18,
            fontFamily: 'Amiri',
            color: Colors.black87,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String nom = data['acheteurNom'] ?? "غير متوفر";
    String prenom = data['acheteurPrenom'] ?? "غير متوفر";
    String naissance = data['acheteurDateNaissance'] ?? "غير متوفر";
    String surface = data['surfaceAchetee']?.toString() ?? "غير متوفر";

    List<dynamic> proprietaires = data['proprietaires'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text("تفاصيل العقد"),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "📜 معلومات العقد",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20),
                buildInfoRow("الاسم", nom),
                buildInfoRow("اللقب", prenom),
                buildInfoRow("تاريخ الولادة", naissance),
                buildInfoRow("المساحة المشتركة", "$surface م²"),
                SizedBox(height: 20),
                Text(
                  "👥 المالكين:",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.right,
                ),
                ...proprietaires.map((p) => buildInfoRow(
                  "${p['nom']} ${p['prenom']}",
                  "CIN: ${p['cin']}",
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
