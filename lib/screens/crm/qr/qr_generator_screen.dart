import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pdf/widgets.dart' as pw;
import 'package:file_saver/file_saver.dart';

import '../../../providers/auth_provider.dart';

class QRGeneratorScreen extends ConsumerStatefulWidget {
  const QRGeneratorScreen({super.key});

  @override
  ConsumerState<QRGeneratorScreen> createState() => _QRGeneratorScreenState();
}

class _QRGeneratorScreenState extends ConsumerState<QRGeneratorScreen> {
  bool _isProcessing = false;

  Future<Uint8List> _generatePngBytes(String data) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: false,
    );
    final picData = await painter.toImageData(2048, format: ui.ImageByteFormat.png);
    return picData!.buffer.asUint8List();
  }

  Future<Uint8List> _generatePdfBytes(String data) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: data,
              width: 200,
              height: 200,
            ),
          );
        },
      ),
    );
    return await pdf.save();
  }

  void _showFormatDialog(BuildContext context, String url, bool isShare) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isShare ? 'Compartir como...' : 'Descargar como...'),
        content: const Text('Elige el formato de archivo:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'png');
            },
            child: const Text('Imagen PNG'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'pdf');
            },
            child: const Text('Documento PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _processAction(BuildContext context, String url, bool isShare, String format) async {
    setState(() => _isProcessing = true);
    try {
      Uint8List bytes;
      String fileName;
      String mimeTypeStr;
      MimeType mimeType;

      if (format == 'png') {
        bytes = await _generatePngBytes(url);
        fileName = 'menu_qr.png';
        mimeTypeStr = 'image/png';
        mimeType = MimeType.png;
      } else {
        bytes = await _generatePdfBytes(url);
        fileName = 'menu_qr.pdf';
        mimeTypeStr = 'application/pdf';
        mimeType = MimeType.pdf;
      }

      if (isShare) {
        final xFile = XFile.fromData(bytes, name: fileName, mimeType: mimeTypeStr);
        await Share.shareXFiles([xFile], text: 'Escanea el código QR para ver nuestro Menú');
      } else {
        await FileSaver.instance.saveFile(
          name: 'menu_qr',
          bytes: bytes,
          fileExtension: format,
          mimeType: mimeType,
        );
      }
      if (!context.mounted) return;
      if (!isShare) {
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Descarga completada con éxito'))
         );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'))
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authServiceProvider);
    final user = auth.usuarioActual;
    
    // Generar la URL pública apuntando al dominio de tu app en Firebase
    final url = user != null ? 'https://menuqr-1298a.web.app/#/menu/${user.uid}' : '';

    return Scaffold(
      appBar: AppBar(title: const Text('Código QR del Menú')),
      body: Center(
        child: url.isEmpty
            ? const Text('Usuario no autenticado')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrImageView(data: url, size: 240),
                  const SizedBox(height: 16),
                  Text(url, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 32),
                  if (_isProcessing)
                    const CircularProgressIndicator()
                  else
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.download),
                          label: const Text('Descargar'),
                          onPressed: () => _showFormatDialog(context, url, false),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.share),
                          label: const Text('Compartir'),
                          onPressed: () => _showFormatDialog(context, url, true),
                        ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}
