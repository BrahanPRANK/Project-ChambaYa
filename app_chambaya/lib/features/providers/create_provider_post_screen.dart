import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';

class CreateProviderPostScreen extends StatefulWidget {
  const CreateProviderPostScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<CreateProviderPostScreen> createState() =>
      _CreateProviderPostScreenState();
}

class _CreateProviderPostScreenState extends State<CreateProviderPostScreen> {
  final description = TextEditingController();
  final picker = ImagePicker();
  final List<Map<String, String>> images = [];
  bool saving = false;

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  Future<void> pickImages() async {
    try {
      final selected = await picker.pickMultiImage(
        imageQuality: 82,
        maxWidth: 1400,
      );
      if (selected.isEmpty) return;

      final remaining = 5 - images.length;
      if (remaining <= 0) {
        if (mounted) showSnack(context, 'Puedes subir hasta 5 fotos.');
        return;
      }

      setState(() => saving = true);
      for (final image in selected.take(remaining)) {
        final upload = await widget.api.uploadBytes(
          path: '/uploads/provider-posts',
          fieldName: 'image',
          bytes: await image.readAsBytes(),
          filename: image.name,
        );
        final data = Map<String, dynamic>.from(upload['data'] as Map);
        final imageUrl = data['imageUrl']?.toString();
        if (imageUrl != null) {
          images.add({
            'imageUrl': imageUrl,
            if (data['cloudinaryPublicId'] != null)
              'cloudinaryPublicId': data['cloudinaryPublicId'].toString(),
          });
        }
      }
      if (mounted) setState(() {});
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo subir la imagen.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> save() async {
    if (description.text.trim().isEmpty && images.isEmpty) {
      showSnack(context, 'Agrega una descripción o al menos una foto.');
      return;
    }

    setState(() => saving = true);
    try {
      await widget.api.post('/provider-posts', {
        'description': description.text.trim().isEmpty
            ? null
            : description.text.trim(),
        'images': images
            .asMap()
            .entries
            .map((entry) => {...entry.value, 'sortOrder': entry.key})
            .toList(),
      });
      if (mounted) {
        showSnack(context, 'Trabajo realizado publicado.');
        Navigator.of(context).pop(true);
      }
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo conectar con el backend.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trabajo realizado')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: description,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Describe el trabajo realizado',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: saving ? null : pickImages,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text('Agregar fotos (${images.length}/5)'),
          ),
          if (images.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final image = images[index];
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          image['imageUrl']!,
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          onPressed: saving
                              ? null
                              : () => setState(() => images.removeAt(index)),
                          icon: const Icon(Icons.close, size: 16),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.publish_outlined),
            label: const Text('Publicar'),
          ),
        ],
      ),
    );
  }
}
