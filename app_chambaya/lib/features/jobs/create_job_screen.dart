import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class CreateJobScreen extends StatefulWidget {
  const CreateJobScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends State<CreateJobScreen> {
  final picker = ImagePicker();
  final title = TextEditingController();
  final description = TextEditingController();
  final budget = TextEditingController();
  final professionSearch = TextEditingController();
  late Future<void> bootstrap;
  List<dynamic> districts = [];
  List<dynamic> professions = [];
  String? districtId;
  final Set<String> selectedProfessionIds = {};
  final List<Map<String, String>> images = [];
  String urgency = 'MEDIUM';
  bool priceToDiscuss = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    bootstrap = loadCatalogs();
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    budget.dispose();
    professionSearch.dispose();
    super.dispose();
  }

  Future<void> loadCatalogs() async {
    final districtData = await widget.api.get('/catalog/districts');
    final professionData = await widget.api.get('/catalog/professions');
    if (mounted) {
      setState(() {
        districts = dataList(districtData);
        professions = dataList(professionData);
      });
    }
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
          path: '/uploads/work-posts',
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
    if (title.text.trim().isEmpty || description.text.trim().isEmpty) {
      showSnack(context, 'Completa los campos obligatorios.');
      return;
    }
    if (selectedProfessionIds.isEmpty) {
      showSnack(context, 'Selecciona al menos un oficio.');
      return;
    }

    setState(() => saving = true);
    try {
      await widget.api.post('/work-posts', {
        'title': title.text.trim(),
        'description': description.text.trim(),
        'budget': priceToDiscuss || budget.text.trim().isEmpty
            ? null
            : budget.text.trim(),
        'urgency': urgency,
        'districtId': districtId,
        'professionIds': selectedProfessionIds.toList(),
        'images': images
            .asMap()
            .entries
            .map((entry) => {...entry.value, 'sortOrder': entry.key})
            .toList(),
      });
      if (mounted) {
        showSnack(context, 'Trabajo publicado correctamente.');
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
      backgroundColor: const Color(0xFFF4F2EE),
      appBar: AppBar(title: const Text('Publicar trabajo')),
      body: FutureBuilder<void>(
        future: bootstrap,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingList();
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalles del trabajo',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: title,
                        label: 'T\u00edtulo del trabajo',
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: description,
                        minLines: 4,
                        maxLines: 8,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          labelText: 'Descripci\u00f3n del trabajo',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Presupuesto',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: budget,
                        label: 'Presupuesto (S/)',
                        keyboardType: TextInputType.number,
                        enabled: !priceToDiscuss && !saving,
                      ),
                      const SizedBox(height: 6),
                      CheckboxListTile(
                        value: priceToDiscuss,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text('Precio a tratar'),
                        subtitle: const Text(
                          'Usalo cuando aun no sabes el monto.',
                        ),
                        onChanged: saving
                            ? null
                            : (value) {
                                setState(() {
                                  priceToDiscuss = value ?? true;
                                  if (priceToDiscuss) budget.clear();
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ubicaci\u00f3n y urgencia',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: districtId,
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF191919),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Distrito',
                        ),
                        items: districts
                            .map(
                              (item) => DropdownMenuItem(
                                value: (item as Map)['id'].toString(),
                                child: Text(
                                  item['name'].toString(),
                                  style: const TextStyle(
                                    color: Color(0xFF191919),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => districtId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: urgency,
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF191919),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Urgencia',
                        ),
                        items: const [
                          DropdownMenuItem(value: 'LOW', child: Text('Baja')),
                          DropdownMenuItem(
                            value: 'MEDIUM',
                            child: Text('Media'),
                          ),
                          DropdownMenuItem(
                            value: 'HIGH',
                            child: Text('Urgente'),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => urgency = value ?? 'MEDIUM'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Oficios requeridos',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: professionSearch,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          labelText: 'Buscar oficio',
                          prefixIcon: Icon(Icons.search, size: 18),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: professions
                            .cast<Map>()
                            .where((item) {
                              final query = professionSearch.text
                                  .trim()
                                  .toLowerCase();
                              if (query.isEmpty) {
                                return selectedProfessionIds.contains(
                                      item['id'].toString(),
                                    ) ||
                                    professions.indexOf(item) < 14;
                              }
                              return item['name']
                                  .toString()
                                  .toLowerCase()
                                  .contains(query);
                            })
                            .map((item) {
                              final id = item['id'].toString();
                              final name = item['name'].toString();
                              final selected = selectedProfessionIds.contains(
                                id,
                              );
                              return FilterChip(
                                label: Text(name),
                                selected: selected,
                                backgroundColor: Colors.white,
                                selectedColor: const Color(0xFFE8F3FF),
                                checkmarkColor: const Color(0xFF0A66C2),
                                side: const BorderSide(
                                  color: Color(0xFFD9D7CF),
                                ),
                                labelStyle: TextStyle(
                                  color: selected
                                      ? const Color(0xFF0A66C2)
                                      : const Color(0xFF191919),
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (value) {
                                  setState(() {
                                    if (value) {
                                      selectedProfessionIds.add(id);
                                    } else {
                                      selectedProfessionIds.remove(id);
                                    }
                                  });
                                },
                              );
                            })
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fotos',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: saving ? null : pickImages,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 18,
                        ),
                        label: Text('Agregar fotos (${images.length}/5)'),
                      ),
                      if (images.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 88,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: images.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final image = images[index];
                              return Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.network(
                                      image['imageUrl']!,
                                      width: 88,
                                      height: 88,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: .5,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: saving
                                            ? null
                                            : () => setState(
                                                () => images.removeAt(index),
                                              ),
                                        icon: const Icon(
                                          Icons.close,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: saving ? null : save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                icon: saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.publish, size: 18),
                label: const Text('Publicar trabajo'),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
