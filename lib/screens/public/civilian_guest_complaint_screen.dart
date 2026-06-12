import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/complaint_provider.dart';

/// "Continue As Civilian" — a no-login, no-account complaint form. The civilian
/// provides their contact details and the issue; on submit the backend stores a
/// CIVILIAN_GUEST complaint and returns a reference number to quote later.
class CivilianGuestComplaintScreen extends StatefulWidget {
  const CivilianGuestComplaintScreen({super.key});
  @override
  State<CivilianGuestComplaintScreen> createState() => _CivilianGuestComplaintScreenState();
}

class _CivilianGuestComplaintScreenState extends State<CivilianGuestComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _priority = 'MEDIUM';
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _landmarkCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final provider = context.read<ComplaintProvider>();
    final reference = await provider.createGuest(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      address: _addressCtrl.text,
      email: _emailCtrl.text,
      title: _titleCtrl.text,
      description: _descCtrl.text,
      priority: _priority,
      landmark: _landmarkCtrl.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (reference != null) {
      await _showReference(reference);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not submit'), backgroundColor: AppColors.red),
      );
    }
  }

  Future<void> _showReference(String reference) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg2,
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.green, size: 22),
            SizedBox(width: 8),
            Text('Complaint submitted', style: TextStyle(color: AppColors.t1, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save this reference number to follow up on your complaint:',
              style: TextStyle(color: AppColors.t2, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.bg3,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SelectableText(
                    reference,
                    style: const TextStyle(
                      color: AppColors.t1, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, color: AppColors.t3, size: 18),
                    tooltip: 'Copy',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: reference));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Reference copied'), backgroundColor: AppColors.bg3),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (mounted) context.pop(); // back to login
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        elevation: 0,
        foregroundColor: AppColors.t1,
        title: const Text('Civilian Complaint', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No account needed. Fill in your details and the issue — you will get a reference number to track it.',
                  style: TextStyle(color: AppColors.t3, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 16),
                _label('Your details'),
                _field(_nameCtrl, 'Full name *',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
                _field(_phoneCtrl, 'Phone number *',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) => (v == null || v.trim().length < 10) ? 'Enter a valid phone' : null),
                _field(_addressCtrl, 'Address *',
                    maxLines: 2,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Address is required' : null),
                _field(_emailCtrl, 'Email (optional)',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return null; // optional
                      return s.contains('@') ? null : 'Enter a valid email';
                    }),
                _field(_landmarkCtrl, 'Landmark (optional)'),
                const SizedBox(height: 8),
                _label('Issue'),
                _field(_titleCtrl, 'Title (e.g. Power outage in kitchen) *',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null),
                _field(_descCtrl, 'Describe the problem *',
                    maxLines: 4,
                    validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 characters' : null),
                const SizedBox(height: 4),
                const Text('Priority', style: TextStyle(color: AppColors.t3, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['LOW', 'MEDIUM', 'HIGH', 'CRITICAL'].map((p) {
                    final sel = _priority == p;
                    return ChoiceChip(
                      label: Text(p[0] + p.substring(1).toLowerCase()),
                      selected: sel,
                      onSelected: (_) => setState(() => _priority = p),
                      backgroundColor: AppColors.bg3,
                      selectedColor: AppColors.orange,
                      labelStyle: TextStyle(color: sel ? Colors.white : AppColors.t2, fontSize: 12),
                      side: const BorderSide(color: AppColors.border),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Submit Complaint', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(t, style: const TextStyle(color: AppColors.t1, fontSize: 14, fontWeight: FontWeight.w600)),
      );

  Widget _field(
    TextEditingController c,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: const TextStyle(color: AppColors.t1, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.t3, fontSize: 14),
          filled: true,
          fillColor: AppColors.bg3,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.orange),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.red),
          ),
        ),
      ),
    );
  }
}
