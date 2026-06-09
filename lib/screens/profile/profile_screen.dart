import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/network/api_client.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/pin_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/drawing_provider.dart';
import '../../widgets/pin_pad.dart';
import '../../widgets/sail_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  bool _biometric = false;
  bool _biometricBusy = false;
  bool _pinSet = false;
  bool _showLogout = false;

  // Stats
  bool _statsLoading = false;
  int _complaintsRaised = 0;
  int _resolved = 0;
  double _slaRate = 0;
  bool _statsLoaded = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStats();
      _loadBiometric();
    });
  }

  Future<void> _loadBiometric() async {
    final enabled = await BiometricService.isEnabled();
    final pinSet = await PinService.isSet();
    if (mounted) {
      setState(() {
        _biometric = enabled;
        _pinSet = pinSet;
      });
    }
  }

  Future<void> _managePin() async {
    if (!_pinSet) {
      await _setOrChangePin(title: 'Create PIN');
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.bg2,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.password, color: AppColors.t1),
              title: const Text('Change PIN',
                  style: TextStyle(color: AppColors.t1)),
              onTap: () => Navigator.pop(ctx, 'change'),
            ),
            ListTile(
              leading: const Icon(Icons.lock_open, color: AppColors.red),
              title: const Text('Remove PIN',
                  style: TextStyle(color: AppColors.red)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == 'change') {
      await _setOrChangePin(title: 'Change PIN');
    } else if (action == 'remove') {
      await PinService.clear();
      if (mounted) {
        setState(() => _pinSet = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN removed')),
        );
      }
    }
  }

  Future<void> _setOrChangePin({required String title}) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _PinManagePage(title: title)),
    );
    if (ok == true && mounted) {
      setState(() => _pinSet = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN saved')),
      );
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    try {
      if (value) {
        final available = await BiometricService.isAvailable();
        if (!available) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('No fingerprint/face is enrolled on this device'),
              backgroundColor: AppColors.warning,
            ));
          }
          return;
        }
        final ok = await BiometricService.authenticate(
          reason: 'Confirm to enable biometric login',
        );
        if (!ok) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Authentication failed'),
              backgroundColor: AppColors.error,
            ));
          }
          return;
        }
        await BiometricService.setEnabled(true);
        if (mounted) {
          setState(() => _biometric = true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Biometric login enabled'),
            backgroundColor: AppColors.success,
          ));
        }
      } else {
        await BiometricService.setEnabled(false);
        if (mounted) {
          setState(() => _biometric = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Biometric login disabled'),
          ));
        }
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    if (_statsLoading || _statsLoaded) return;
    setState(() => _statsLoading = true);
    try {
      final resp = await ApiClient.instance.dio.get(ApiEndpoints.myStats);
      final body = resp.data as Map<String, dynamic>;
      final d = body['data'] as Map<String, dynamic>? ?? {};
      if (mounted) {
        setState(() {
          _complaintsRaised = d['complaintsRaised'] as int? ?? 0;
          _resolved = d['resolved'] as int? ?? 0;
          _slaRate = (d['slaRate'] as num?)?.toDouble() ?? 0;
          _statsLoaded = true;
        });
      }
    } catch (_) {
      // silently keep zero values — stats are non-critical
    } finally {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    try {
      await ApiClient.instance.dio.put(
        ApiEndpoints.me,
        data: {
          'name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
        },
      );
      if (mounted) {
        setState(() => _editing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(extractError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showChangePassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  Future<void> _downloadAllDrawings() async {
    final p = context.read<DrawingProvider>();
    if (p.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No drawings to download yet')),
      );
      return;
    }
    final items = List.from(p.items);
    int done = 0;
    for (final d in items) {
      if (d.type != 'dwg' && d.type != 'dxf') {
        await p.downloadPdf(d.id);
        done++;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Downloading… $done/${items.length}'),
              duration: const Duration(milliseconds: 800),
            ),
          );
        }
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Downloaded $done drawing(s) for offline access'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.orange)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1, -1),
                  end: Alignment(1, 1),
                  colors: [Color(0xFF0F2A4A), AppColors.bg1],
                ),
                border:
                    Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InitialsAvatar(name: user.name, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_editing)
                              Column(
                                children: [
                                  TextField(
                                    controller: _nameCtrl,
                                    style: const TextStyle(
                                      color: AppColors.t1,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      fillColor: AppColors.bg3,
                                      hintText: 'Full name',
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _phoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    style: const TextStyle(
                                      color: AppColors.t1,
                                      fontSize: 13,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      fillColor: AppColors.bg3,
                                      hintText: 'Phone number',
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                user.name,
                                style: const TextStyle(
                                  color: AppColors.t1,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                user.role,
                                user.locationName ?? user.department ?? ''
                              ]
                                  .where((s) => s.isNotEmpty)
                                  .join(' · '),
                              style: const TextStyle(
                                color: AppColors.t2,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${user.employeeId} · ${user.email}',
                              style: const TextStyle(
                                color: AppColors.t3,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          if (_editing) {
                            _saveProfile();
                          } else {
                            setState(() => _editing = true);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(60, 32),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                        child: Text(_editing ? 'Save' : 'Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _StatTile(
                        value: _statsLoading ? '…' : '$_complaintsRaised',
                        label: 'Complaints Raised',
                      ),
                      const SizedBox(width: 8),
                      _StatTile(
                        value: _statsLoading ? '…' : '$_resolved',
                        label: 'Resolved',
                      ),
                      const SizedBox(width: 8),
                      _StatTile(
                        value: _statsLoading ? '…' : '${_slaRate.toStringAsFixed(0)}%',
                        label: 'SLA Rate',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SectionLabel('Preferences'),
            ),
            _SettingGroup(
              children: [
                _Setting(
                  label: 'Biometric Login',
                  subtitle: 'Require fingerprint / face to open the app',
                  trailing: _biometricBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.orange),
                        )
                      : Switch(
                          value: _biometric,
                          onChanged: _toggleBiometric,
                        ),
                ),
                _Setting(
                  label: 'App PIN',
                  subtitle: _pinSet
                      ? '6-digit PIN is set — tap to change or remove'
                      : 'Set a 6-digit PIN for quick unlock',
                  onTap: _managePin,
                  trailing: const Icon(Icons.chevron_right,
                      size: 18, color: AppColors.t3),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SectionLabel('Account'),
            ),
            _SettingGroup(
              children: [
                _Setting(
                  label: 'Change Password',
                  onTap: _showChangePassword,
                  trailing: const Icon(Icons.chevron_right,
                      size: 18, color: AppColors.t3),
                ),
                _Setting(
                  label: 'Download All Drawings',
                  subtitle: 'For offline access',
                  onTap: _downloadAllDrawings,
                  trailing: const Icon(Icons.chevron_right,
                      size: 18, color: AppColors.t3),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: _showLogout
                  ? _LogoutConfirm(
                      onCancel: () => setState(() => _showLogout = false),
                      onConfirm: _signOut,
                    )
                  : InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _showLogout = true),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppColors.red.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.red.withValues(alpha: 0.2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Sign Out',
                          style: TextStyle(
                            color: AppColors.red,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Change Password Bottom Sheet ──────────────────────────────────────────

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();
  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    if (_newCtrl.text.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ApiClient.instance.dio.post(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': _currentCtrl.text,
          'newPassword': _newCtrl.text,
        },
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() => _error = extractError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Change Password',
              style: TextStyle(
                color: AppColors.t1,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
              const SizedBox(height: 12),
            ],
            _PasswordField(controller: _currentCtrl, label: 'Current Password'),
            const SizedBox(height: 12),
            _PasswordField(controller: _newCtrl, label: 'New Password'),
            const SizedBox(height: 12),
            _PasswordField(controller: _confirmCtrl, label: 'Confirm New Password'),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('UPDATE PASSWORD'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      style: const TextStyle(color: AppColors.t1),
      decoration: InputDecoration(
        labelText: widget.label,
        fillColor: AppColors.bg3,
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? Icons.visibility_off : Icons.visibility,
            color: AppColors.t3,
            size: 18,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

// ─── Shared widgets ────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.t1,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.t3,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingGroup extends StatelessWidget {
  const _SettingGroup({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      decoration: const BoxDecoration(
        color: AppColors.bg2,
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        children: List.generate(children.length, (i) {
          return Container(
            decoration: BoxDecoration(
              border: i < children.length - 1
                  ? const Border(
                      bottom: BorderSide(color: AppColors.border),
                    )
                  : null,
            ),
            child: children[i],
          );
        }),
      ),
    );
  }
}

class _Setting extends StatelessWidget {
  const _Setting({
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTap,
  });
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.t1,
                      fontSize: 14,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppColors.t3,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _LogoutConfirm extends StatelessWidget {
  const _LogoutConfirm({required this.onCancel, required this.onConfirm});
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Text(
            'Sign out of SAIL MIOM?',
            style: TextStyle(
              color: AppColors.t1,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "You'll need to log in again to access the app.",
            style: TextStyle(color: AppColors.t3, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.red.withValues(alpha: 0.12),
                    foregroundColor: AppColors.red,
                  ),
                  child: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two-step (enter → confirm) page for setting or changing the quick-unlock PIN.
/// Pops `true` once a valid matching PIN is saved.
class _PinManagePage extends StatefulWidget {
  const _PinManagePage({required this.title});
  final String title;
  @override
  State<_PinManagePage> createState() => _PinManagePageState();
}

class _PinManagePageState extends State<_PinManagePage> {
  String _first = '';
  String _value = '';
  bool _confirm = false;
  bool _error = false;
  bool _busy = false;

  Future<void> _onCompleted(String v) async {
    if (!_confirm) {
      setState(() {
        _first = v;
        _value = '';
        _confirm = true;
        _error = false;
      });
      return;
    }
    if (v != _first) {
      setState(() {
        _error = true;
        _value = '';
        _confirm = false;
        _first = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PINs did not match — try again')),
      );
      return;
    }
    setState(() => _busy = true);
    final ok = await PinService.setPin(v);
    if (!mounted) return;
    Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        title: Text(widget.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Text(
              _confirm ? 'Re-enter to confirm' : 'Enter a 6-digit PIN',
              style: const TextStyle(color: AppColors.t2, fontSize: 14),
            ),
            const SizedBox(height: 28),
            if (_busy)
              const CircularProgressIndicator(color: AppColors.orange)
            else
              PinPad(
                value: _value,
                onChanged: (v) => setState(() {
                  _value = v;
                  _error = false;
                }),
                onCompleted: _onCompleted,
                error: _error,
              ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
