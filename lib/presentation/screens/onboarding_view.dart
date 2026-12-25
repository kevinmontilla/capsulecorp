import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import '../widgets/ship_kit.dart';
import '../../core/config/theme/ship_palette.dart';

class OnboardingView extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingView({super.key, required this.onComplete});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final StorageService _storage = StorageService();
  
  String _gender = 'male';
  DateTime? _birthDate;
  final _birthDateController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightTargetController = TextEditingController();
  String _activityLevel = 'Moderada';
  bool _isLoading = false;

  void _updateBirthDateDisplay() {
    if (_birthDate != null) {
      _birthDateController.text = "${_birthDate!.day.toString().padLeft(2, '0')}/${_birthDate!.month.toString().padLeft(2, '0')}/${_birthDate!.year}";
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);
    final cred = await SyncService().signInWithGoogle();
    
    if (SyncService().currentUser != null) {
      await SyncService().currentUser!.reload();
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (cred != null) {
        if (_storage.getBool('profile_completed') == true) {
          widget.onComplete();
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sincronizando perfil...")));
        // If after 5 seconds it doesn't navigate, it means they don't have profile in cloud
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted && !(_storage.getBool('profile_completed') ?? false)) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No se encontró perfil previo, por favor completa el formulario.")));
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al vincular cuenta.")));
      }
    }
  }

  void _saveProfile() {
    if (_heightController.text.isEmpty || _weightTargetController.text.isEmpty || _birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Por favor completa todos los campos (incluyendo fecha de nacimiento)")));
      return;
    }

    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightTargetController.text);

    if (height == null || weight == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Los valores deben ser números válidos")));
      return;
    }

    _storage.setBool('profile_completed', true);
    _storage.setString('user_gender', _gender);
    _storage.setString('user_birth_date', _birthDate!.toIso8601String());
    _storage.setString('user_height', height.toString());
    _storage.setDouble('user_target_weight', weight);
    _storage.setString('user_activity', _activityLevel);

    SyncService().pushMetadata('profile_completed', true);
    SyncService().pushMetadata('user_gender', _gender);
    SyncService().pushMetadata('user_birth_date', _birthDate!.toIso8601String());
    SyncService().pushMetadata('user_height', height.toString());
    SyncService().pushMetadata('user_target_weight', weight);
    SyncService().pushMetadata('user_activity', _activityLevel);

    widget.onComplete();
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime.now().subtract(const Duration(days: 25 * 365)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _updateBirthDateDisplay();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ship = ShipPalette.of(context);
    final user = SyncService().currentUser;
    final linked = user != null && !user.isAnonymous;
    final soft = TextStyle(color: ship.inkSoft, fontSize: 15, height: 1.35);

    return Scaffold(
      backgroundColor: ship.wall,
      body: ShipBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 28),
                child: Column(
                  children: [
                    const ShipEmblem(size: 84),
                    const SizedBox(height: 16),
                    Text('Bienvenido a Capsule Corp',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: ship.ink, fontSize: 25, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('Ajusta tu perfil para calibrar el entrenamiento.',
                        textAlign: TextAlign.center, style: soft),
                    const SizedBox(height: 24),
                    ShipConsole(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: linked
                              ? Row(
                                  children: [
                                    Icon(Icons.check_circle,
                                        color: ship.readable(AppColors.actionMintAccent)),
                                    const SizedBox(width: 10),
                                    Text('Cuenta de Google vinculada',
                                        style: TextStyle(color: ship.ink, fontSize: 15.5)),
                                  ],
                                )
                              : _isLoading
                                  ? const Center(child: CircularProgressIndicator())
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text('¿Ya tienes perfil? Recupéralo con tu cuenta.',
                                            style: soft),
                                        const SizedBox(height: 12),
                                        ShipButton(
                                          label: 'Continuar con Google',
                                          icon: Icons.login,
                                          kind: ShipActionKind.plain,
                                          onTap: _handleSignIn,
                                        ),
                                      ],
                                    ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ShipTabs(
                                items: const [(null, 'Guerrero'), (null, 'Guerrera')],
                                index: _gender == 'male' ? 0 : 1,
                                onChanged: (i) =>
                                    setState(() => _gender = i == 0 ? 'male' : 'female'),
                              ),
                              const SizedBox(height: 18),
                              TextField(
                                controller: _birthDateController,
                                readOnly: true,
                                onTap: _pickBirthDate,
                                decoration: const InputDecoration(
                                  labelText: 'Fecha de nacimiento',
                                  hintText: 'Día/mes/año',
                                  suffixIcon: Icon(Icons.calendar_today, size: 20),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _heightController,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                          labelText: 'Altura', suffixText: 'cm'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _weightTargetController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(
                                          labelText: 'Peso objetivo', suffixText: 'kg'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              ShipButton(
                                  label: 'Subir a bordo',
                                  icon: Icons.rocket_launch,
                                  height: 56,
                                  onTap: _saveProfile),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
