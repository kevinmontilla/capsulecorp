import '../../core/config/theme/ship_palette.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/theme_provider.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/storage_service.dart';
import '../widgets/ship_kit.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  User? _user;
  bool _isLoading = false;

  String _gender = 'male';
  StreamSubscription<User?>? _authSub;

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _user = SyncService().currentUser;
    _gender = StorageService().getString('user_gender') ?? 'male';
    
    // Listen to changes to update UI automatically
    _authSub = SyncService().authChanges.listen((user) {
      if (mounted) {
        setState(() {
          _user = user;
        });
      }
    });
  }


  void _showEditNameDialog() {
    final controller = TextEditingController(text: _user?.displayName);
    showDialog(
      context: context,
      builder: (context) => ShipDialog(
        title: 'Tu nombre',
        actions: [
          ShipAction('Cancelar', () => Navigator.pop(context), kind: ShipActionKind.plain),
          ShipAction('Guardar', () async {
            if (controller.text.isEmpty || _user == null) return;
            await _user!.updateDisplayName(controller.text);
            await _user!.reload();
            if (!mounted) return;
            setState(() => _user = SyncService().currentUser);
            if (context.mounted) Navigator.pop(context);
          }),
        ],
        child: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Tu nombre de guerrero'),
        ),
      ),
    );
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);
    final cred = await SyncService().signInWithGoogle();
    
    // Force reload to ensure metadata is fresh
    if (SyncService().currentUser != null) {
      await SyncService().currentUser!.reload();
      setState(() {
        _user = SyncService().currentUser;
      });
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (cred != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Identidad Saiyan Verificada.")));
      } else {
        final error = SyncService().lastAuthError ?? "Cancelado por usuario o Error desconocido";
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $error"), duration: const Duration(seconds: 10)));
      }
    }
  }

  Future<void> _handleSignOut() async {
    final confirm = await askShip(
      context,
      title: '¿Cerrar sesión?',
      message: 'Tus datos siguen guardados en tu cuenta. Podrás volver a entrar cuando quieras.',
      yes: 'Cerrar sesión',
      danger: true,
    );
    if (!confirm) return;

    setState(() => _isLoading = true);
    await SyncService().signOut();
    if (mounted) {
      setState(() {
        _isLoading = false;
        _user = SyncService().currentUser;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sesión cerrada. Volviendo a modo incógnito.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sin identidad en la nube el perfil funciona igual, en modo local.
    final ship = ShipPalette.of(context);
    final isAnon = _user?.isAnonymous ?? true;
    final name = isAnon ? 'Sin cuenta vinculada' : _user?.displayName ?? 'Guerrero Z';
    final photo = _user?.photoURL;

    return Scaffold(
      backgroundColor: ship.wall,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ShipBackdrop(
            child: SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 32),
                children: [
                  ShipConsole(
                    children: [
                      ShipHeader(title: 'Perfil', onBack: () => Navigator.pop(context)),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 32,
                                  backgroundColor: AppColors.capsuleCorpBlue,
                                  foregroundImage: photo == null ? null : NetworkImage(photo),
                                  child: const Icon(Icons.person, size: 34, color: Colors.white),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              color: ship.ink,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700)),
                                      Text(
                                          isAnon
                                              ? 'Guardado en este dispositivo'
                                              : _user?.email ?? '',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: ship.inkSoft, fontSize: 14)),
                                    ],
                                  ),
                                ),
                                if (!isAnon)
                                  IconButton(
                                    tooltip: 'Cambiar nombre',
                                    icon: Icon(Icons.edit, size: 20, color: ship.inkSoft),
                                    onPressed: _showEditNameDialog,
                                  ),
                              ],
                            ),
                            if (!isAnon) ...[
                              const SizedBox(height: 14),
                              ShipTabs(
                                items: const [(null, 'Guerrero Z'), (null, 'Guerrera Z')],
                                index: _gender == 'male' ? 0 : 1,
                                onChanged: (i) {
                                  setState(() => _gender = i == 0 ? 'male' : 'female');
                                  StorageService().setString('user_gender', _gender);
                                },
                              ),
                            ],
                            if (isAnon) ...[
                              const SizedBox(height: 14),
                              Text(
                                'Si borras los datos del navegador, se pierden. Vincula una cuenta para guardarlos también en la nube.',
                                style: TextStyle(
                                    color: ship.inkSoft, fontSize: 14.5, height: 1.35),
                              ),
                            ],
                            const SizedBox(height: 16),
                            if (_isLoading)
                              const Center(child: CircularProgressIndicator())
                            else if (isAnon)
                              ShipButton(
                                  label: 'Vincular con Google',
                                  icon: Icons.link,
                                  onTap: _handleSignIn)
                            else
                              ShipButton(
                                  label: 'Cerrar sesión',
                                  icon: Icons.logout,
                                  kind: ShipActionKind.plain,
                                  onTap: _handleSignOut),
                          ],
                        ),
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final night = ref.watch(themeProvider) == ThemeMode.dark;
                          return Semantics(
                            toggled: night,
                            label: 'Modo noche',
                            excludeSemantics: true,
                            onTap: () => ref.read(themeProvider.notifier).toggleTheme(),
                            child: InkWell(
                              onTap: () => ref.read(themeProvider.notifier).toggleTheme(),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(18, 8, 16, 10),
                                child: Row(
                                  children: [
                                    Icon(night ? Icons.dark_mode : Icons.light_mode,
                                        color: ship.ink),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text('Modo noche',
                                          style: TextStyle(color: ship.ink, fontSize: 16)),
                                    ),
                                    ShipLever(on: night, color: AppColors.actionOrange),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const _PhysicalProfileCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhysicalProfileCard extends StatefulWidget {
  const _PhysicalProfileCard();

  @override
  State<_PhysicalProfileCard> createState() => _PhysicalProfileCardState();
}

class _PhysicalProfileCardState extends State<_PhysicalProfileCard> {
  final StorageService _storage = StorageService();
  DateTime? _birthDate;
  final _birthDateController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightTargetController = TextEditingController();
  String _activityLevel = 'Moderada';
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    final birthDateStr = _storage.getString('user_birth_date');
    if (birthDateStr != null) {
      _birthDate = DateTime.tryParse(birthDateStr);
    } else {
      final ageStr = _storage.getString('user_age');
      if (ageStr != null) {
        final age = int.tryParse(ageStr) ?? 25;
        _birthDate = DateTime.now().subtract(Duration(days: age * 365));
      }
    }
    _updateBirthDateDisplay();
    _heightController.text = _storage.getString('user_height') ?? '175';
    _weightTargetController.text = (_storage.getDouble('user_target_weight') ?? 70).toString().replaceFirst(RegExp(r'\.0$'), '');
    _activityLevel = _storage.getString('user_activity') ?? 'Moderada';
  }

  void _updateBirthDateDisplay() {
    if (_birthDate != null) {
      _birthDateController.text = "${_birthDate!.day.toString().padLeft(2, '0')}/${_birthDate!.month.toString().padLeft(2, '0')}/${_birthDate!.year}";
    } else {
      _birthDateController.text = "";
    }
  }

  String _getAgeSuffix() {
    if (_birthDate == null) return '';
    final today = DateTime.now();
    int age = today.year - _birthDate!.year;
    if (today.month < _birthDate!.month || (today.month == _birthDate!.month && today.day < _birthDate!.day)) {
      age--;
    }
    return '$age años';
  }

  void _saveProfile() {
    if (_birthDate != null) {
      final isoStr = _birthDate!.toIso8601String();
      _storage.setString('user_birth_date', isoStr);
      SyncService().pushMetadata('user_birth_date', isoStr);
    }
    _storage.setString('user_height', _heightController.text);
    SyncService().pushMetadata('user_height', _heightController.text);
    
    final tw = double.tryParse(_weightTargetController.text);
    if (tw != null) {
      _storage.setDouble('user_target_weight', tw);
      SyncService().pushMetadata('user_target_weight', tw);
    } else {
      _storage.remove('user_target_weight');
      SyncService().pushMetadata('user_target_weight', null);
    }
    _storage.setString('user_activity', _activityLevel);
    SyncService().pushMetadata('user_activity', _activityLevel);
    
    // Also ensure profile_completed is true
    _storage.setBool('profile_completed', true);
    SyncService().pushMetadata('profile_completed', true);
    
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil físico guardado')));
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
    final fields = [
      ('Nacimiento', _birthDateController, _getAgeSuffix(), _pickBirthDate),
      ('Altura', _heightController, 'cm', null),
      ('Peso objetivo', _weightTargetController, 'kg', null),
    ];
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Expanded(
                  child: Text(label, style: TextStyle(color: ship.inkSoft, fontSize: 15))),
              Text(value,
                  style:
                      TextStyle(color: ship.ink, fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return ShipConsole(
      children: [
        ShipHeader(
          title: 'Perfil físico',
          actions: [
            if (!_isEditing)
              TextButton(
                onPressed: () => setState(() => _isEditing = true),
                child: const Text('Editar',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        if (!_isEditing) ...[
          for (final (label, controller, suffix, _) in fields)
            row(label,
                controller.text.isEmpty ? 'Sin indicar' : '${controller.text} $suffix'.trim()),
          row('Actividad', _activityLevel),
        ] else
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, controller, suffix, onTap) in fields) ...[
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    readOnly: onTap != null,
                    onTap: onTap,
                    decoration: InputDecoration(labelText: label, suffixText: suffix),
                  ),
                  const SizedBox(height: 14),
                ],
                DropdownButtonFormField<String>(
                  initialValue: _activityLevel,
                  decoration: const InputDecoration(labelText: 'Nivel de actividad'),
                  items: ['Sedentaria', 'Ligera', 'Moderada', 'Intensa']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _activityLevel = v);
                  },
                ),
                const SizedBox(height: 16),
                ShipButton(label: 'Guardar', icon: Icons.save, onTap: _saveProfile),
              ],
            ),
          ),
      ],
    );
  }
}
