import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// "User selects a role to log in" (SAMS-REQ-101).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.student;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    final r = context.read<AppController>().login(_role, _id.text, _password.text);
    if (!r.ok) setState(() => _error = r.message);
  }

  @override
  Widget build(BuildContext context) {
    final users = context.read<AppController>().allUsers;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E2A55), Color(0xFF3B2F6B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.accent,
                            child: Icon(Icons.rocket_launch, size: 16, color: Color(0xFF3B2A00)),
                          ),
                          SizedBox(width: 8),
                          Text('UMPSA  |  PUPUK', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                        ]),
                        SizedBox(height: 12),
                        Text(AppConfig.brand, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        SizedBox(height: 6),
                        Text(
                          'Register your company, find competitions that fit your project, '
                          'and track your entrepreneurship KPI.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Sign in as', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in UserRole.values)
                        ChoiceChip(
                          label: Text(r.label),
                          selected: _role == r,
                          onSelected: (_) => setState(() {
                            _role = r;
                            _error = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _id,
                    textCapitalization: TextCapitalization.characters,
                    decoration: deco(_role == UserRole.student ? 'Matric number' : 'Staff number',
                        hint: _role == UserRole.student ? 'e.g. CB23001' : 'e.g. S04117',
                        prefix: const Icon(Icons.badge_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    onSubmitted: (_) => _login(),
                    decoration: deco('Password', prefix: const Icon(Icons.lock_outline)).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
                    ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                    onPressed: _login,
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      leading: const Icon(Icons.people_outline),
                      title: const Text('Demo accounts'),
                      subtitle: const Text('Password for all: pass123', style: TextStyle(fontSize: 12)),
                      children: [
                        for (final u in users)
                          ListTile(
                            dense: true,
                            leading: UserAvatar(u.name, radius: 14),
                            title: Text(u.name),
                            subtitle: Text('${u.id}  |  ${u.role.label}  |  ${u.faculty}'),
                            onTap: () => setState(() {
                              _role = u.role;
                              _id.text = u.id;
                              _password.text = u.password;
                              _error = null;
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('${AppConfig.appName} v${AppConfig.version}',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
