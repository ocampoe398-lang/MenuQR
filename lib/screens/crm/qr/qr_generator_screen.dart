import 'dart:ui' as ui;
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../providers/auth_provider.dart';
import '../../../utils/japandi_theme.dart';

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
    if (len <= 4) return 22.0;
    if (len <= 8) return 15.0;
    if (len <= 15) return 11.5;
    if (len <= 25) return 9.0;
    return 7.5;
  }

  Future<Uint8List> _generatePngBytes(String data) async {
    try {
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 4.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          return byteData.buffer.asUint8List();
        }
      }
    } catch (e) {
      debugPrint('Error capturando RepaintBoundary QR: $e');
    }

    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      gapless: false,
    );
    final picData =
        await painter.toImageData(2048, format: ui.ImageByteFormat.png);
    return picData!.buffer.asUint8List();
  }

  Future<Uint8List> _generatePdfBytes(
      String data, Uint8List pngBytes, String nombreNegocio) async {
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
                  style:
                      const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          );
        },
      ),
    );
    return await pdf.save();
  }

  void _showFormatDialog(
      BuildContext context, String url, bool isShare, String nombreNegocio) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isShare ? 'Compartir código QR' : 'Descargar código QR'),
        content:
            const Text('Elegí el formato ideal para tus mesas o redes:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'png', nombreNegocio);
            },
            child: const Text('Imagen PNG'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAction(context, url, isShare, 'pdf', nombreNegocio);
            },
            child: const Text('Documento PDF (A4)'),
          ),
        ],
      ),
    );
  }

  Future<void> _processAction(BuildContext context, String url, bool isShare,
      String format, String nombreNegocio) async {
    setState(() => _isProcessing = true);
    try {
      Uint8List bytes;
      String sanitizedName = nombreNegocio
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_');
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
        final xFile =
            XFile.fromData(bytes, name: fileName, mimeType: mimeTypeStr);
        await Share.shareXFiles([xFile],
            text:
                'Escaneá el código QR de $nombreNegocio para ver nuestra Carta Digital');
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
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: JapandiColors.terracottaError,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _copiarEnlace(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enlace de tu carta copiado al portapapeles')),
      );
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

    final url =
        user != null ? 'https://menuqr-1298a.web.app/#/menu/${user.uid}' : '';

    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(title: const Text('Código QR de Mesa')),
      body: Center(
        child: url.isEmpty
            ? const Text('Usuario no autenticado')
            : SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: JapandiColors.ceramicWhite,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: JapandiColors.stoneBorder),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: JapandiColors.matchaSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'LISTO PARA IMPRIMIR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: JapandiColors.deepMoss,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          nombreNegocio,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: JapandiColors.sumiInk,
                            letterSpacing: -0.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tus clientes escanean este código en la mesa y ven tu carta actualizada al instante.',
                          style: TextStyle(
                            fontSize: 13,
                            color: JapandiColors.bambooGray,
                            height: 1.35,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 22),

                        // Tarjeta capturable del QR
                        RepaintBoundary(
                          key: _qrKey,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: JapandiColors.stoneBorder, width: 1.5),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                QrImageView(
                                  data: url,
                                  size: 250,
                                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                                  padding: EdgeInsets.zero,
                                ),
                                Container(
                                  width: 80,
                                  height: 80,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: JapandiColors.ceramicWhite,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: JapandiColors.deepMoss,
                                        width: 2.5),
                                  ),
                                  child: Center(
                                    child: Text(
                                      nombreNegocio.toUpperCase(),
                                      textAlign: TextAlign.center,
                                      maxLines: 4,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: JapandiColors.sumiInk,
                                        fontWeight: FontWeight.w900,
                                        fontSize:
                                            _calculateFontSize(nombreNegocio),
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

                        // Link copiable
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: JapandiColors.hinokiPaper,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: JapandiColors.stoneBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.link_rounded,
                                  size: 16, color: JapandiColors.bambooGray),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SelectableText(
                                  url,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: JapandiColors.bambooGray,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.copy_rounded, size: 17),
                                tooltip: 'Copiar enlace',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _copiarEnlace(context, url),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        if (_isProcessing)
                          const CircularProgressIndicator(
                            color: JapandiColors.deepMoss,
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FilledButton.icon(
                                icon: const Icon(Icons.download_rounded,
                                    size: 19),
                                label: const Text('Descargar QR (PDF o PNG)'),
                                onPressed: () => _showFormatDialog(
                                    context, url, false, nombreNegocio),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.copy_rounded,
                                          size: 17),
                                      label: const Text('Copiar Link'),
                                      onPressed: () =>
                                          _copiarEnlace(context, url),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.share_outlined,
                                          size: 17),
                                      label: const Text('Compartir'),
                                      onPressed: () => _showFormatDialog(
                                          context, url, true, nombreNegocio),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
