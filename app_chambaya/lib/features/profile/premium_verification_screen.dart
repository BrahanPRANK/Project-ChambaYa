import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import 'face_liveness_screen.dart';

class PremiumVerificationScreen extends StatefulWidget {
  const PremiumVerificationScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PremiumVerificationScreen> createState() =>
      _PremiumVerificationScreenState();
}

class _PremiumVerificationScreenState extends State<PremiumVerificationScreen> {
  static const _primary = Color(0xFF14A6D9);
  static const _success = Color(0xFF159A73);

  final picker = ImagePicker();
  final dniController = TextEditingController();
  final noteController = TextEditingController();
  final Map<String, Map<String, String?>> photos = {
    'selfie': {'url': null, 'publicId': null},
    'front': {'url': null, 'publicId': null},
    'back': {'url': null, 'publicId': null},
  };

  bool loading = false;
  bool livenessPassed = false;
  double? smileProbability;

  @override
  void dispose() {
    dniController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<Map<String, String?>> _uploadPhoto(XFile photo) async {
    final upload = await widget.api.uploadBytes(
      path: '/uploads/verifications',
      fieldName: 'image',
      bytes: await photo.readAsBytes(),
      filename: photo.name,
    );
    final data = Map<String, dynamic>.from(upload['data'] as Map);
    return {
      'url': data['imageUrl']?.toString(),
      'publicId': data['cloudinaryPublicId']?.toString(),
    };
  }

  Future<void> startFaceVerification() async {
    final result = await Navigator.of(context).push<FaceLivenessResult>(
      MaterialPageRoute(builder: (_) => const FaceLivenessScreen()),
    );
    if (result == null || !mounted) return;

    setState(() => loading = true);
    try {
      final upload = await _uploadPhoto(result.photo);
      if (!mounted) return;
      setState(() {
        photos['selfie'] = upload;
        livenessPassed = true;
        smileProbability = result.smileProbability;
      });
      showSnack(context, 'Rostro y sonrisa verificados correctamente.');
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo subir la captura facial.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickDocumentPhoto(String key, ImageSource source) async {
    if (!livenessPassed) {
      showSnack(context, 'Completa primero la verificacion facial.');
      return;
    }

    try {
      final photo = await picker.pickImage(
        source: source,
        imageQuality: 86,
        maxWidth: 1600,
      );
      if (photo == null) return;

      setState(() => loading = true);
      final upload = await _uploadPhoto(photo);
      if (!mounted) return;
      setState(() => photos[key] = upload);
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo subir la foto.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> chooseDocumentPhoto(String key) async {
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
    if (source != null) await pickDocumentPhoto(key, source);
  }

  Future<void> submit() async {
    final dni = dniController.text.trim();
    final selfie = photos['selfie']?['url'];
    final front = photos['front']?['url'];

    if (!livenessPassed || selfie == null) {
      showSnack(context, 'Completa la verificacion de rostro y sonrisa.');
      return;
    }
    if (!RegExp(r'^\d{8}$').hasMatch(dni)) {
      showSnack(context, 'Ingresa un DNI valido de 8 digitos.');
      return;
    }
    if (front == null) {
      showSnack(context, 'Agrega la foto frontal de tu DNI.');
      return;
    }

    setState(() => loading = true);
    try {
      await widget.api.post('/verifications', {
        'documentNumber': dni,
        'livenessPassed': true,
        'smileProbability': smileProbability,
        'selfieUrl': selfie,
        'selfieCloudinaryPublicId': photos['selfie']?['publicId'],
        'documentFrontUrl': front,
        'documentFrontCloudinaryPublicId': photos['front']?['publicId'],
        'documentBackUrl': photos['back']?['url'],
        'documentBackCloudinaryPublicId': photos['back']?['publicId'],
        'note': noteController.text.trim().isEmpty
            ? 'Verificacion de identidad para Premium'
            : noteController.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (error.statusCode == 409 && mounted) {
        Navigator.of(context).pop(true);
        return;
      }
      if (mounted) showSnack(context, error.message);
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificacion de identidad')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const _VerificationIntro(),
          const SizedBox(height: 16),
          _StepHeader(
            number: 1,
            title: 'Prueba de presencia',
            completed: livenessPassed,
          ),
          const SizedBox(height: 10),
          _LivenessCard(
            completed: livenessPassed,
            loading: loading,
            smileProbability: smileProbability,
            imageUrl: photos['selfie']?['url'],
            onStart: loading ? null : startFaceVerification,
          ),
          const SizedBox(height: 22),
          _StepHeader(
            number: 2,
            title: 'Documento de identidad',
            completed:
                livenessPassed &&
                RegExp(r'^\d{8}$').hasMatch(dniController.text.trim()) &&
                photos['front']?['url'] != null,
            enabled: livenessPassed,
          ),
          const SizedBox(height: 10),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: livenessPassed ? 1 : 0.45,
            child: IgnorePointer(
              ignoring: !livenessPassed,
              child: Column(
                children: [
                  TextField(
                    controller: dniController,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Numero de DNI',
                      hintText: '8 digitos',
                      prefixIcon: Icon(Icons.badge_outlined),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DocumentPhotoCard(
                    title: 'DNI frontal',
                    subtitle:
                        'Asegurate de que la foto, los nombres y el numero sean legibles.',
                    required: true,
                    imageUrl: photos['front']?['url'],
                    onPick: loading ? null : () => chooseDocumentPhoto('front'),
                  ),
                  _DocumentPhotoCard(
                    title: 'DNI reverso',
                    subtitle:
                        'Recomendado para que el administrador complete la revision.',
                    imageUrl: photos['back']?['url'],
                    onPick: loading ? null : () => chooseDocumentPhoto('back'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Nota opcional',
              hintText: 'Agrega una aclaracion para el administrador.',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: loading ? null : submit,
            icon: loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            label: const Text('Enviar a revision'),
          ),
          const SizedBox(height: 10),
          const Text(
            'La deteccion facial se procesa en el dispositivo. La aprobacion final corresponde al administrador.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF60737A),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationIntro extends StatelessWidget {
  const _VerificationIntro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F7FC),
        border: Border.all(color: const Color(0xFFB9E7F5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.security_outlined,
            color: _PremiumVerificationScreenState._primary,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verificacion segura en dos pasos',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17313A),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Primero confirmamos que hay una persona presente y que puede sonreir. Luego habilitamos el registro del DNI.',
                  style: TextStyle(color: Color(0xFF4F6871), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.number,
    required this.title,
    required this.completed,
    this.enabled = true,
  });

  final int number;
  final String title;
  final bool completed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = completed
        ? _PremiumVerificationScreenState._success
        : enabled
        ? _PremiumVerificationScreenState._primary
        : const Color(0xFF90A4AE);
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: completed
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : Text(
                  '$number',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            color: enabled ? const Color(0xFF17313A) : const Color(0xFF78909A),
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _LivenessCard extends StatelessWidget {
  const _LivenessCard({
    required this.completed,
    required this.loading,
    required this.smileProbability,
    required this.imageUrl,
    required this.onStart,
  });

  final bool completed;
  final bool loading;
  final double? smileProbability;
  final String? imageUrl;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: completed ? const Color(0xFF9ADCC8) : const Color(0xFFD7EEF5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 74,
            height: 82,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7FB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: imageUrl == null
                ? Icon(
                    Icons.face_outlined,
                    size: 36,
                    color: completed
                        ? _PremiumVerificationScreenState._success
                        : _PremiumVerificationScreenState._primary,
                  )
                : Image.network(imageUrl!, fit: BoxFit.cover),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  completed ? 'Prueba completada' : 'Rostro y sonrisa',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17313A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  completed
                      ? 'Presencia confirmada${smileProbability == null ? '' : ' al ${(smileProbability! * 100).round()}% de sonrisa'}.'
                      : 'Usaremos la camara frontal para detectar un solo rostro y solicitar una sonrisa.',
                  style: const TextStyle(
                    color: Color(0xFF60737A),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onStart,
                  icon: Icon(
                    completed ? Icons.refresh : Icons.camera_alt_outlined,
                    size: 18,
                  ),
                  label: Text(completed ? 'Repetir prueba' : 'Iniciar camara'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentPhotoCard extends StatelessWidget {
  const _DocumentPhotoCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.onPick,
    this.required = false,
  });

  final String title;
  final String subtitle;
  final String? imageUrl;
  final VoidCallback? onPick;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (required)
                  const Text(
                    'Obligatorio',
                    style: TextStyle(
                      color: Color(0xFFE85D75),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF60737A), height: 1.35),
            ),
            const SizedBox(height: 10),
            Container(
              height: imageUrl == null ? 130 : 190,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFD7EEF5)),
                borderRadius: BorderRadius.circular(8),
                color: const Color(0xFFF3FBFD),
              ),
              child: imageUrl == null
                  ? const Icon(Icons.badge_outlined, size: 44)
                  : Image.network(imageUrl!, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(imageUrl == null ? 'Agregar foto' : 'Cambiar foto'),
            ),
          ],
        ),
      ),
    );
  }
}
