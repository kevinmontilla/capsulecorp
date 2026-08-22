import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/theme_provider.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/sync_service.dart';
import '../../core/services/storage_service.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  User? _user;
  bool _isLoading = false;

  String _gender = 'male';

  @override
  void initState() {
    super.initState();
    _user = SyncService().currentUser;
    _gender = StorageService().getString('user_gender') ?? 'male';
    
    // Listen to changes to update UI automatically
    FirebaseAuth.instance.authStateChanges().listen((user) {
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
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('EDITAR NOMBRE', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
          decoration: const InputDecoration(hintText: 'Tu nombre de guerrero'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR', style: TextStyle(color: Colors.grey))),
          TextButton(onPressed: () async {
            if (controller.text.isNotEmpty && _user != null) {
              await _user!.updateDisplayName(controller.text);
              await _user!.reload();
              setState(() {
                _user = FirebaseAuth.instance.currentUser;
              });
              Navigator.pop(context);
            }
          }, child: const Text('GUARDAR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);
    final cred = await SyncService().signInWithGoogle();
    
    // Force reload to ensure metadata is fresh
    if (FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.currentUser!.reload();
      setState(() {
        _user = FirebaseAuth.instance.currentUser;
      });
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (cred != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Identidad Saiyan Verificada.")));
      } else {
        final error = SyncService().lastAuthError ?? "Cancelado por usuario o Error desconocido";
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $error"), duration: const Duration(seconds: 10), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _handleSignOut() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          title: const Text('¿Cerrar Sesión?', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('¿Estás seguro de que deseas salir de tu cuenta?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('CERRAR SESIÓN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    await SyncService().signOut();
    if (mounted) {
      setState(() {
        _isLoading = false;
        _user = FirebaseAuth.instance.currentUser;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sesión cerrada. Volviendo a modo incógnito.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) return const Center(child: CircularProgressIndicator());

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.grey[400] : Colors.grey[700];

    final bool isAnon = _user!.isAnonymous;
    final String displayName = _user!.displayName ?? "Guerrero Z";
    final String email = _user!.email ?? "Sin Registro";
    final String uid = _user!.uid;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("PERFIL DE USUARIO", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5, color: textColor)),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 1. Identity Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isAnon ? Colors.yellow : AppColors.capsuleGreen),
                boxShadow: [
                  BoxShadow(color: (isAnon ? Colors.yellow : AppColors.capsuleGreen).withOpacity(0.1), blurRadius: 20)
                ]
              ),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: isAnon ? Colors.yellow : AppColors.capsuleGreen, width: 3),
                      boxShadow: [BoxShadow(color: (isAnon ? Colors.yellow : AppColors.capsuleGreen).withOpacity(0.3), blurRadius: 15)],
                      image: _user!.photoURL != null 
                        ? DecorationImage(image: NetworkImage(_user!.photoURL!), fit: BoxFit.cover)
                        : null,
                    ),
                    child: _user!.photoURL == null
                       ? Icon(isAnon ? Icons.question_mark : Icons.person, size: 50, color: textColor)
                       : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // NAME (Editable or Display)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          isAnon ? "IDENTIDAD DESCONOCIDA" : displayName.toUpperCase(), 
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor, letterSpacing: 1), 
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                      if (!isAnon) 
                        IconButton(
                          icon: Icon(Icons.edit, size: 16, color: Colors.grey[600]),
                          onPressed: _showEditNameDialog,
                        )
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // GENDER SELECTOR (Explicit)
                  if (!isAnon)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.withOpacity(0.2))
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _GenderOption(
                            label: "HOMBRE", 
                            isSelected: _gender == 'male', 
                            onTap: () { setState(() => _gender = 'male'); StorageService().setString('user_gender', 'male'); }
                          ),
                          _GenderOption(
                            label: "MUJER", 
                            isSelected: _gender == 'female', 
                            onTap: () { setState(() => _gender = 'female'); StorageService().setString('user_gender', 'female'); }
                          ),
                        ],
                      ),
                    ),

                  // SUBTITLE (Based on Gender)
                  if (!isAnon)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
                      ),
                      child: Text(_gender == 'male' ? "GUERRERO Z" : "GUERRERA Z", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.primary, letterSpacing: 2)),
                    ),
                  
                  const SizedBox(height: 8),
                  Text(email, style: TextStyle(color: subTextColor, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text("ID: ${uid.substring(0, 8)}...", style: TextStyle(color: Colors.grey[600], fontSize: 10, fontFamily: 'monospace')),
                  const SizedBox(height: 24),
                  
                  if (_isLoading)
                     const CircularProgressIndicator()
                  else if (isAnon)
                    _SyncButton(
                      label: "VINCULAR CUENTA GOOGLE", 
                      icon: Icons.link, 
                      color: AppColors.primary, 
                      onTap: _handleSignIn
                    )
                  else
                    _SyncButton(
                      label: "CERRAR SESIÓN", 
                      icon: Icons.logout, 
                      color: Colors.red, 
                      onTap: _handleSignOut
                    ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),

            // 2. Physical Profile
            const _PhysicalProfileCard(),

            const SizedBox(height: 24),
            // 3. Theme Toggle
            Consumer(
              builder: (context, ref, _) {
                 // Check current theme from provider to ensure switch is in sync
                 final themeMode = ref.watch(themeProvider);
                 final isDarkMode = themeMode == ThemeMode.dark;

                 return Container(
                   decoration: BoxDecoration(
                     color: theme.colorScheme.surface,
                     borderRadius: BorderRadius.circular(8),
                     border: Border.all(color: Colors.grey.withOpacity(0.3)),
                   ),
                   child: SwitchListTile(
                     title: Text("MODO NOCTURNO", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace', color: textColor)),
                     secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: textColor),
                     value: isDarkMode,
                     activeColor: AppColors.primary,
                     onChanged: (val) {
                       ref.read(themeProvider.notifier).toggleTheme();
                     },
                   ),
                 );
              }
            ),
            
            const SizedBox(height: 24),
            
            if (isAnon)
              Text(
                "ADVERTENCIA: Estás usando una cuenta temporal. Si borras los datos del navegador, perderás tu progreso. Vincula una cuenta para guardar tus datos en la nube permanentemente.",
                style: TextStyle(color: isDark ? Colors.yellow : Colors.orange[900], fontSize: 12),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

class _GenderOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderOption({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 12
          ),
        ),
      ),
    );
  }
}

class _SyncButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  
  const _SyncButton({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }
}

class _TerminalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isGood;
  const _TerminalRow({required this.label, required this.value, required this.isGood});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? Colors.grey[500] : Colors.grey[700];
    final valueColor = isGood ? AppColors.capsuleGreen : Colors.orange;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: labelColor, fontSize: 12, fontFamily: 'monospace')),
          Text(value, style: TextStyle(color: valueColor, fontSize: 12, fontFamily: 'monospace', fontWeight: FontWeight.bold)),
        ],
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
    _weightTargetController.text = _storage.getDouble('user_target_weight')?.toString() ?? '70';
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
    if (_birthDate == null) return "años";
    final today = DateTime.now();
    int age = today.year - _birthDate!.year;
    if (today.month < _birthDate!.month || (today.month == _birthDate!.month && today.day < _birthDate!.day)) {
      age--;
    }
    return "($age años)";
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.capsuleGreen.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("PERFIL FÍSICO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: Icon(_isEditing ? Icons.save : Icons.edit, color: AppColors.capsuleGreen),
                onPressed: () {
                  if (_isEditing) {
                    _saveProfile();
                  } else {
                    setState(() { _isEditing = true; });
                  }
                },
              )
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ProfileField(
                  label: "NACIMIENTO",
                  controller: _birthDateController,
                  suffix: _getAgeSuffix(),
                  isEditing: _isEditing,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _birthDate ?? DateTime.now().subtract(const Duration(days: 25 * 365)),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() {
                        _birthDate = picked;
                        _updateBirthDateDisplay();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _ProfileField(
                  label: "ALTURA",
                  controller: _heightController,
                  suffix: "cm",
                  isEditing: _isEditing,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ProfileField(
                  label: "PESO OBJETIVO",
                  controller: _weightTargetController,
                  suffix: "kg",
                  isEditing: _isEditing,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text("NIVEL DE ACTIVIDAD", style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          _isEditing 
            ? DropdownButton<String>(
                value: _activityLevel,
                isExpanded: true,
                dropdownColor: theme.cardColor,
                items: ['Sedentaria', 'Ligera', 'Moderada', 'Intensa']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _activityLevel = val);
                },
              )
            : Text(_activityLevel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String suffix;
  final bool isEditing;
  final VoidCallback? onTap;

  const _ProfileField({
    required this.label,
    required this.controller,
    required this.suffix,
    required this.isEditing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        isEditing 
          ? TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              readOnly: onTap != null,
              onTap: onTap,
              decoration: InputDecoration(
                suffixText: suffix,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(controller.text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(width: 4),
                Text(suffix, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
      ],
    );
  }
}
