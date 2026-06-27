import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';

class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({
    super.key,
    required this.api,
    required this.targetType,
    required this.targetId,
    this.reportedUserId,
  });

  final ApiClient api;
  final String targetType;
  final String targetId;
  final String? reportedUserId;

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final picker = ImagePicker();
  final descriptionController = TextEditingController();
  final List<Map<String, String?>> images = [];
  String reason = 'SCAM';
  bool loading = false;

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> addImage() async {
    if (images.length >= 5) {
      showSnack(context, 'Puedes adjuntar hasta 5 imagenes.');
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de galeria'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      setState(() => loading = true);
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1400,
      );
      if (picked == null) return;

      final upload = await widget.api.uploadBytes(
        path: '/uploads/reports',
        fieldName: 'image',
        bytes: await picked.readAsBytes(),
        filename: picked.name,
      );
      final data = Map<String, dynamic>.from(upload['data'] as Map);
      setState(() {
        images.add({
          'imageUrl': data['imageUrl']?.toString(),
          'cloudinaryPublicId': data['cloudinaryPublicId']?.toString(),
        });
      });
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo subir la imagen.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> submit() async {
    if (descriptionController.text.trim().length < 10) {
      showSnack(context, 'Describe el caso con un poco mas de detalle.');
      return;
    }

    setState(() => loading = true);
    try {
      await widget.api.post('/reports', {
        'reportedUserId': widget.reportedUserId,
        'targetType': widget.targetType,
        'targetId': widget.targetId,
        'reason': reason,
        'description': descriptionController.text.trim(),
        'evidenceImages': images,
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar problema')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Usa reportes solo para casos reales. El admin revisara el detalle y las evidencias antes de tomar accion.',
            style: TextStyle(color: Color(0xFF666666)),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: reason,
            decoration: const InputDecoration(labelText: 'Motivo'),
            items: const [
              DropdownMenuItem(value: 'SCAM', child: Text('Posible estafa')),
              DropdownMenuItem(
                value: 'FAKE_PROFILE',
                child: Text('Perfil falso'),
              ),
              DropdownMenuItem(value: 'FAKE_JOB', child: Text('Trabajo falso')),
              DropdownMenuItem(value: 'NO_SHOW', child: Text('No se presento')),
              DropdownMenuItem(
                value: 'DAMAGE',
                child: Text('Daños o perjuicio'),
              ),
              DropdownMenuItem(
                value: 'HARASSMENT',
                child: Text('Acoso o amenaza'),
              ),
              DropdownMenuItem(
                value: 'OFFENSIVE_LANGUAGE',
                child: Text('Lenguaje ofensivo'),
              ),
              DropdownMenuItem(value: 'SPAM', child: Text('Spam')),
              DropdownMenuItem(value: 'OTHER', child: Text('Otro')),
            ],
            onChanged: (value) => setState(() => reason = value ?? reason),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descriptionController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Detalle del caso',
              hintText:
                  'Explica que paso, cuando paso y que evidencia adjuntas.',
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Evidencias',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final image in images)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    image['imageUrl']!,
                    width: 92,
                    height: 92,
                    fit: BoxFit.cover,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: loading ? null : addImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Agregar'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: loading ? null : submit,
            icon: loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.report_outlined),
            label: const Text('Enviar reporte'),
          ),
        ],
      ),
    );
  }
}
