import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/billing_baba_pairing_parser.dart';

class BillingBabaQrScannerScreen extends StatefulWidget {
  const BillingBabaQrScannerScreen({super.key});

  @override
  State<BillingBabaQrScannerScreen> createState() =>
      _BillingBabaQrScannerScreenState();
}

class _BillingBabaQrScannerScreenState extends State<BillingBabaQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    autoStart: false,
  );

  bool _handled = false;
  bool? _cameraGranted;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (!mounted) return;
    if (!status.isGranted) {
      setState(() => _cameraGranted = false);
      return;
    }
    setState(() => _cameraGranted = true);
    await _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    final material = BillingBabaPairingMaterial.parseQrPayload(raw);
    if (material == null || material.challengeCode == null) return;
    _handled = true;
    Navigator.of(context).pop(material);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Billing Baba QR')),
      body: switch (_cameraGranted) {
        null => const Center(child: CircularProgressIndicator()),
        false => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Camera permission is required to scan the Billing Baba pairing QR.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        true => MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
        ),
      },
    );
  }
}
