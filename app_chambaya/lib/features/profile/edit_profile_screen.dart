import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.api, required this.user});

  final ApiClient api;
  final Map<String, dynamic> user;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final picker = ImagePicker();
  late final TextEditingController name;
  late final TextEditingController description;
  late final TextEditingController years;
  late final TextEditingController secondarySearch;
  late Future<void> bootstrap;
  List<dynamic> districts = [];
  List<dynamic> professions = [];
  String? districtId;
  String? mainProfessionId;
  final Set<String> selectedSecondaryProfessionIds = {};
  String? profilePicture;
  String availability = 'AVAILABLE';
  bool saving = false;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.user['name']?.toString() ?? '');
    description = TextEditingController(
      text: widget.user['description']?.toString() ?? '',
    );
    years = TextEditingController(
      text: widget.user['yearsExperience']?.toString() ?? '',
    );
    secondarySearch = TextEditingController();
    districtId = widget.user['districtId']?.toString();
    mainProfessionId = widget.user['mainProfessionId']?.toString();
    for (final item in (widget.user['secondaryProfessions'] as List?) ?? []) {
      final profession = (item as Map?)?['profession'] as Map?;
      final id =
          profession?['id']?.toString() ?? item?['professionId']?.toString();
      if (id != null) selectedSecondaryProfessionIds.add(id);
    }
    profilePicture = widget.user['profilePicture']?.toString();
    availability = widget.user['availability']?.toString() ?? 'AVAILABLE';
    bootstrap = loadCatalogs();
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    years.dispose();
    secondarySearch.dispose();
    super.dispose();
  }

  Future<void> loadCatalogs() async {
    final districtData = await widget.api.get('/catalog/districts');
    final professionData = await widget.api.get('/catalog/professions');
    districts = dataList(districtData);
    professions = dataList(professionData);
  }

  Future<void> pickAndUploadPhoto() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );
      if (image == null) return;

      setState(() => saving = true);
      final upload = await widget.api.uploadBytes(
        path: '/uploads/profile',
        fieldName: 'image',
        bytes: await image.readAsBytes(),
        filename: image.name,
      );
      final data = Map<String, dynamic>.from(upload['data'] as Map);
      setState(() => profilePicture = data['imageUrl']?.toString());
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      final updated = await widget.api.patch('/users/me', {
        'name': name.text.trim(),
        'description': description.text.trim().isEmpty
            ? null
            : description.text.trim(),
        'yearsExperience': years.text.trim().isEmpty ? null : years.text.trim(),
        'districtId': districtId,
        'mainProfessionId': mainProfessionId,
        'secondaryProfessionIds': selectedSecondaryProfessionIds
            .where((id) => id != mainProfessionId)
            .toList(),
        'profilePicture': profilePicture,
        'availability': availability,
      });

      if (mounted) {
        showSnack(context, 'Perfil actualizado.');
        Navigator.of(context).pop(updated['data']);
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
      appBar: AppBar(title: const Text('Editar perfil')),
      body: FutureBuilder<void>(
        future: bootstrap,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingList();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: () {
                setState(() {
                  bootstrap = loadCatalogs();
                });
              },
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundImage: profilePicture == null
                                ? null
                                : NetworkImage(profilePicture!),
                            child: profilePicture == null
                                ? Text(
                                    initials(
                                      name.text.isEmpty ? 'U' : name.text,
                                    ),
                                    style: const TextStyle(fontSize: 24),
                                  )
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A66C2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: IconButton(
                                onPressed: saving ? null : pickAndUploadPhoto,
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 18,
                                ),
                                color: Colors.white,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informaci\u00f3n personal',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(controller: name, label: 'Nombre'),
                      const SizedBox(height: 12),
                      TextField(
                        controller: description,
                        minLines: 3,
                        maxLines: 5,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          labelText: 'Descripci\u00f3n',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: years,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          labelText: 'A\u00f1os de experiencia',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ubicaci\u00f3n y oficio',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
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
                        onChanged: saving
                            ? null
                            : (value) => setState(() => districtId = value),
                      ),
                      const SizedBox(height: 12),
                      Autocomplete<Map>(
                        initialValue: TextEditingValue(
                          text:
                              professions
                                  .where(
                                    (item) =>
                                        (item as Map)['id'].toString() ==
                                        mainProfessionId,
                                  )
                                  .map(
                                    (item) => (item as Map)['name'].toString(),
                                  )
                                  .firstOrNull ??
                              '',
                        ),
                        displayStringForOption: (option) =>
                            option['name']?.toString() ?? '',
                        optionsBuilder: (value) {
                          final query = value.text.trim().toLowerCase();
                          if (query.isEmpty) return professions.cast<Map>();
                          return professions.cast<Map>().where(
                            (item) => item['name']
                                .toString()
                                .toLowerCase()
                                .contains(query),
                          );
                        },
                        onSelected: (option) => setState(
                          () => mainProfessionId = option['id'].toString(),
                        ),
                        fieldViewBuilder:
                            (context, controller, focusNode, onFieldSubmitted) {
                              return TextField(
                                controller: controller,
                                focusNode: focusNode,
                                enabled: !saving,
                                style: const TextStyle(fontSize: 14),
                                decoration: const InputDecoration(
                                  labelText: 'Escribe tu oficio principal',
                                ),
                              );
                            },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: secondarySearch,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(
                          labelText: 'Buscar suboficios',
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
                              final id = item['id']?.toString();
                              if (id == mainProfessionId) return false;
                              final query = secondarySearch.text
                                  .trim()
                                  .toLowerCase();
                              if (query.isEmpty) {
                                return selectedSecondaryProfessionIds.contains(
                                      id,
                                    ) ||
                                    professions.indexOf(item) < 12;
                              }
                              return item['name']
                                  .toString()
                                  .toLowerCase()
                                  .contains(query);
                            })
                            .map((item) {
                              final id = item['id'].toString();
                              final selected = selectedSecondaryProfessionIds
                                  .contains(id);
                              return FilterChip(
                                label: Text(item['name'].toString()),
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
                                onSelected: saving
                                    ? null
                                    : (value) {
                                        setState(() {
                                          if (value) {
                                            selectedSecondaryProfessionIds.add(
                                              id,
                                            );
                                          } else {
                                            selectedSecondaryProfessionIds
                                                .remove(id);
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
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Disponibilidad',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'AVAILABLE',
                            label: Text('Disponible'),
                            icon: Icon(Icons.check_circle_outline, size: 16),
                          ),
                          ButtonSegment(
                            value: 'BUSY',
                            label: Text('Ocupado'),
                            icon: Icon(Icons.schedule_outlined, size: 16),
                          ),
                        ],
                        selected: {availability},
                        onSelectionChanged: saving
                            ? null
                            : (value) =>
                                  setState(() => availability = value.first),
                      ),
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
                    : const Icon(Icons.save_outlined, size: 18),
                label: const Text('Guardar perfil'),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
