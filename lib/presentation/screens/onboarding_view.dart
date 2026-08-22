import 'package:flutter/material.dart';
import '../../core/config/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/sync_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    
    if (FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.currentUser!.reload();
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (cred != null) {
        // Just wait for SyncService listeners to pull metadata.
        // The wrapper will auto-navigate if profile_completed comes down.
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sincronizando perfil...")));
        // If after 5 seconds it doesn't navigate, it means they don't have profile in cloud
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted && !(_storage.getBool('profile_completed') ?? false)) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No se encontró perfil previo, por favor completa el formulario.")));
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al vincular cuenta."), backgroundColor: Colors.red));
      }
    }
  }

  void _saveProfile() {
    if (_heightController.text.isEmpty || _weightTargetController.text.isEmpty || _birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Por favor completa todos los campos (incluyendo fecha de nacimiento)"), backgroundColor: Colors.red));
      return;
    }

    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightTargetController.text);

    if (height == null || weight == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Los valores deben ser números válidos"), backgroundColor: Colors.red));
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: const Center(
                  child: Icon(Icons.science, color: AppColors.primary, size: 40),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "BIENVENIDO A\nCAPSULE CORP",
                textAlign: TextAlign.center,
                style: TextStyle(color: textColor, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2),
              ),
              const SizedBox(height: 8),
              Text(
                "Configura tu perfil para calibrar tu entrenamiento.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 40),
              
              // Login Button
              if (FirebaseAuth.instance.currentUser != null && !FirebaseAuth.instance.currentUser!.isAnonymous)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    border: Border.all(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                       Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                       SizedBox(width: 8),
                       Text("CUENTA DE GOOGLE VINCULADA", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              else if (!_isLoading)
                InkWell(
                  onTap: _handleSignIn,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primary),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                         Icon(Icons.login, color: AppColors.primary, size: 20),
                         SizedBox(width: 8),
                         Text("CONTINUAR CON GOOGLE", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                )
              else
                const Center(child: CircularProgressIndicator()),
              
              if (FirebaseAuth.instance.currentUser == null || FirebaseAuth.instance.currentUser!.isAnonymous) ...[
                const SizedBox(height: 40),
                const Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text("O CONFIGURA TU PERFIL MANUALMENTE", style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    Expanded(child: Divider(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 40),
              ] else
                const SizedBox(height: 40),
              
              Text("IDENTIDAD", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _GenderCard(
                      label: "GUERRERO",
                      isSelected: _gender == 'male',
                      onTap: () => setState(() => _gender = 'male'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _GenderCard(
                      label: "GUERRERA",
                      isSelected: _gender == 'female',
                      onTap: () => setState(() => _gender = 'female'),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),

              Text("FECHA DE NACIMIENTO", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              InkWell(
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
                child: TextField(
                  controller: _birthDateController,
                  enabled: false,
                  style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: theme.cardColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    hintText: 'DD/MM/YYYY',
                    hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5)),
                    suffixIcon: const Icon(Icons.calendar_today, color: AppColors.primary),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("ALTURA (cm)", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: theme.cardColor,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                            hintText: '175',
                            hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5))
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("OBJETIVO (kg)", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _weightTargetController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: theme.cardColor,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                            hintText: '70',
                            hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5))
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 40),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _saveProfile,
                child: const Text("INICIAR ENTRENAMIENTO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1)),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  
  const _GenderCard({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.2) : Theme.of(context).cardColor,
          border: Border.all(color: isSelected ? AppColors.primary : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label, 
            style: TextStyle(
              color: isSelected ? AppColors.primary : Colors.grey,
              fontWeight: FontWeight.bold,
              letterSpacing: 1
            )
          ),
        ),
      ),
    );
  }
}
