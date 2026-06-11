import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/photo_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';

/// PUBLIC civilian form to raise a house-maintenance complaint.
class CreateHouseComplaintScreen extends StatefulWidget {
  const CreateHouseComplaintScreen({super.key});
  @override
  State<CreateHouseComplaintScreen> createState() => _CreateHouseComplaintScreenState();
}

class _CreateHouseComplaintScreenState extends State<CreateHouseComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _priority = 'MEDIUM';
  final List<File> _photos = [];
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    if (u != null) {
      _ownerCtrl.text = u.name;
      _phoneCtrl.text = u.phoneNumber ?? u.phone ?? '';
    }
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _landmarkCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final picked = await pickPhotos(context);
    if (picked.isNotEmpty) setState(() => _photos.addAll(picked));
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final provider = context.read<ComplaintProvider>();
    final created = await provider.createHouse(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      priority: _priority,
      address: _addressCtrl.text.trim(),
      houseOwnerName: _ownerCtrl.text.trim(),
      houseOwnerPhone: _phoneCtrl.text.trim(),
      landmark: _landmarkCtrl.text.trim(),
    );
    if (created != null && _photos.isNotEmpty && created.id != 0) {
      await provider.uploadAttachments(created.id, _photos);
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complaint submitted'), backgroundColor: AppColors.green),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not submit'), backgroundColor: AppColors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        elevation: 0,
        foregroundColor: AppColors.t1,
        title: const Text('House Maintenance Request', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Your details'),
                _field(_ownerCtrl, 'House owner name',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                _field(_phoneCtrl, 'Contact phone',
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) => (v == null || v.trim().length < 10) ? 'Enter a valid phone' : null),
                _field(_addressCtrl, 'House address',
                    maxLines: 2,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Address is required' : null),
                _field(_landmarkCtrl, 'Landmark (optional)'),
                const SizedBox(height: 8),
                _label('Issue'),
                _field(_titleCtrl, 'Title (e.g. Power outage in kitchen)',
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null),
                _field(_descCtrl, 'Describe the problem',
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
                const SizedBox(height: 18),
                _label('Photos (optional)'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ..._photos.asMap().entries.map((e) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(e.value, width: 72, height: 72, fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: -6, right: -6,
                              child: IconButton(
                                icon: const Icon(Icons.cancel, color: AppColors.red, size: 20),
                                onPressed: () => setState(() => _photos.removeAt(e.key)),
                              ),
                            ),
                          ],
                        )),
                    GestureDetector(
                      onTap: _pickPhotos,
                      child: Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.bg3,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.add_a_photo_outlined, color: AppColors.t3),
                      ),
                    ),
                  ],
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
                        : const Text('Submit Request', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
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
