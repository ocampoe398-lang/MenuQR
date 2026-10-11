import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pdf/pdf.dart';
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
  final GlobalKey _qrKey = GlobalKey();

  double _calculateFontSize(String text) {
    final len = text.trim().length;
    if (len <= 4) return 24.0;
    if (len <= 8) return 16.0;
    if (len <= 15) return 12.0;
    if (len <= 25) return 9.5;
    return 8.0;
  }

  Future<Uint8List> _generatePngBytes(String data) async {
    try {
      final boundary = _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 4.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          return byteData.buffer.asUint8List();
        }
      }
    } catch (e) {
      debugPrint('Error capturando RepaintBoundary QR: $e');
    }

    // Fallback estándar en caso de que no esté listo el contexto
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      gapless: false,
    );
    final picData = await painter.toImageData(2048, format: ui.ImageByteFormat.png);
    return picData!.buffer.asUint8List();
  }

  Future<Uint8List> _generatePdfBytes(String data, Uint8List pngBytes, String nombreNegocio) async {
    final pdf = pw.Document();
    final qrImage = pw.MemoryImage(pngBytes);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  nombreNegocio.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 26,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Escaneá el código QR para ver nuestra Carta Digital',
                  style: const pw.TextStyle(fontSize: 14),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 24),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400, width: 1),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Image(qrImage, width: 280, height: 280),
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  data,
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
      ),
    );
    return await pdf.save();
  }

  void _showFormatDialog(BuildContext context, String url, bool isShare, String nombreNegocio) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isShare ? 'Compartir como...' : 'Descargar como...'),
        content: const Text('Elige el formato de archivo:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'png', nombreNegocio);
            },
            child: const Text('Imagen PNG'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'pdf', nombreNegocio);
            },
            child: const Text('Documento PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _processAction(BuildContext context, String url, bool isShare, String format, String nombreNegocio) async {
    setState(() => _isProcessing = true);
    try {
      Uint8List bytes;
      String sanitizedName = nombreNegocio.replaceAll(RegExp(r'[^\w\s]+'), '').replaceAll(' ', '_');
      if (sanitizedName.isEmpty) sanitizedName = 'menu_qr';
      String fileName;
      String mimeTypeStr;
      MimeType mimeType;

      if (format == 'png') {
        bytes = await _generatePngBytes(url);
        fileName = 'qr_$sanitizedName.png';
        mimeTypeStr = 'image/png';
        mimeType = MimeType.png;
      } else {
        final pngBytes = await _generatePngBytes(url);
        bytes = await _generatePdfBytes(url, pngBytes, nombreNegocio);
        fileName = 'qr_$sanitizedName.pdf';
        mimeTypeStr = 'application/pdf';
        mimeType = MimeType.pdf;
      }

      if (isShare) {
        final xFile = XFile.fromData(bytes, name: fileName, mimeType: mimeTypeStr);
        await Share.shareXFiles([xFile], text: 'Escanea el código QR de $nombreNegocio para ver la Carta Digital');
      } else {
        await FileSaver.instance.saveFile(
          name: fileName.replaceAll('.png', '').replaceAll('.pdf', ''),
          bytes: bytes,
          fileExtension: format,
          mimeType: mimeType,
        );
      }
      if (!context.mounted) return;
      if (!isShare) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Descarga completada con éxito')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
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
    final perfil = ref.watch(usuarioProfileProvider).asData?.value;
    final nombreNegocio = (perfil?.nombreNegocio.isNotEmpty == true)
        ? perfil!.nombreNegocio
        : 'Mi Negocio';
    
    // Generar la URL pública apuntando al dominio de tu app en Firebase
    final url = user != null ? 'https://menuqr-1298a.web.app/#/menu/${user.uid}' : '';

    return Scaffold(
      appBar: AppBar(title: const Text('Código QR del Menú')),
      body: Center(
        child: url.isEmpty
            ? const Text('Usuario no autenticado')
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nombreNegocio,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1E2C),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Código QR con el nombre de tu negocio en el centro',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    // Widget capturable con el QR y el badge central
                    RepaintBoundary(
                      key: _qrKey,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            QrImageView(
                              data: url,
                              size: 260,
                              errorCorrectionLevel: QrErrorCorrectLevel.H,
                              padding: EdgeInsets.zero,
                            ),
                            Container(
                              width: 82,
                              height: 82,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.black, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 4,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  nombreNegocio.toUpperCase(),
                                  textAlign: TextAlign.center,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w900,
                                    fontSize: _calculateFontSize(nombreNegocio),
                                    height: 1.05,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SelectableText(
                      url,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 24),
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
                            onPressed: () => _showFormatDialog(context, url, false, nombreNegocio),
                          ),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.share),
                            label: const Text('Compartir'),
                            onPressed: () => _showFormatDialog(context, url, true, nombreNegocio),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

