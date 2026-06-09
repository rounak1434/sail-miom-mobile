import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_routes.dart';
import '../../core/services/photo_picker.dart';
import '../../data/models/reference_data.dart';
import '../../providers/complaint_provider.dart';
import '../../widgets/sail_widgets.dart';

class CreateComplaintScreen extends StatefulWidget {
  const CreateComplaintScreen({super.key});
  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen> {
  static const _steps = ['Basic Info', 'Location', 'Safety & Media', 'Review'];

  int _step = 0;
  bool _submitting = false;
  bool _submitted = false;
  String? _createdNumber;

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _installCtrl = TextEditingController();
  final _safetyCtrl = TextEditingController();
  String _priority = '';
  LocationRef? _location;
  InstallationTypeRef? _type;
  String? _downtime;
  bool _safety = false;
  final List<File> _photos = [];

  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComplaintProvider>().loadReferenceData();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _installCtrl.dispose();
    _safetyCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    final e = <String, String>{};
    if (_step == 0) {
      if (_titleCtrl.text.trim().isEmpty) {
        e['title'] = 'Title is required';
      } else if (_titleCtrl.text.length > 100) {
        e['title'] = 'Max 100 characters';
      }
      if (_descCtrl.text.trim().isEmpty) {
        e['desc'] = 'Description is required';
      } else if (_descCtrl.text.length < 10) {
        e['desc'] = 'Please provide at least 10 characters';
      }
      if (_priority.isEmpty) e['priority'] = 'Select a priority';
    }
    if (_step == 1) {
      if (_location == null) e['location'] = 'Select a location';
      if (_type == null) e['type'] = 'Select installation type';
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(e);
    });
    return e.isEmpty;
  }

  void _next() {
    if (!_validate()) return;
    setState(() => _step = (_step + 1).clamp(0, _steps.length - 1));
  }

  void _prev() {
    setState(() {
      _errors.clear();
      _step = (_step - 1).clamp(0, _steps.length - 1);
    });
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final p = context.read<ComplaintProvider>();
    final c = await p.create(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      priority: _priority.toUpperCase(),
      locationId: _location!.id,
      installationTypeId: _type!.id,
      safetyConcern: _safety,
      safetyDescription: _safety ? _safetyCtrl.text.trim() : null,
      estimatedDowntime: _downtime,
    );
    // Attach photos once the complaint exists on the server (id > 0).
    // Offline complaints (id 0) sync later; photos can be added from the detail
    // screen once they're synced.
    if (c != null && c.id > 0 && _photos.isNotEmpty) {
      await p.uploadAttachments(c.id, _photos);
    }
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = c != null;
      _createdNumber = c?.complaintNumber;
    });
    if (c != null) {
      Future.delayed(const Duration(milliseconds: 2200), () {
        if (!mounted) return;
        // id 0 means it was queued offline — go to the list, not a detail page
        // that doesn't exist on the server yet.
        if (c.id > 0) {
          context.go(AppRoutes.complaintDetail(c.id));
        } else {
          context.go(AppRoutes.complaints);
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(p.error ?? 'Could not create complaint'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) return _buildSuccess();
    final p = context.watch<ComplaintProvider>();
    final isLast = _step == _steps.length - 1;

    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: _step == 0
              ? () => Navigator.maybePop(context)
              : _prev,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Raise Complaint'),
            Text(
              'Step ${_step + 1} of ${_steps.length}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: AppColors.t3,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _Stepper(currentStep: _step, steps: _steps),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_step == 0) ..._buildStep0(),
                if (_step == 1) ..._buildStep1(p),
                if (_step == 2) ..._buildStep2(),
                if (_step == 3) ..._buildStep3(),
              ],
            ),
          ),
          if (!isLast)
            SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.bg2,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FilledButton.icon(
                      onPressed: _next,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(140, 44),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: Text(_step == _steps.length - 2 ? 'Review' : 'Continue'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.green.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.green, width: 2),
                  ),
                  child: const Icon(Icons.check,
                      color: AppColors.green, size: 36),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Complaint Raised!',
                  style: TextStyle(
                    color: AppColors.t1,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your complaint has been submitted',
                  style: TextStyle(color: AppColors.t2, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  _createdNumber ?? '',
                  style: const TextStyle(
                    color: AppColors.orange,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Redirecting…',
                  style: TextStyle(color: AppColors.t3, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep0() {
    return [
      _FieldLabel('Complaint title *', error: _errors['title']),
      TextField(
        controller: _titleCtrl,
        maxLength: 100,
        style: const TextStyle(color: AppColors.t1, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Brief, specific description…',
          errorText: _errors['title'],
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      _FieldLabel('Detailed description *', error: _errors['desc']),
      TextField(
        controller: _descCtrl,
        maxLines: 4,
        style: const TextStyle(color: AppColors.t1, fontSize: 14),
        decoration: const InputDecoration(
          hintText:
              'Describe the fault in detail — symptoms, observations, impact…',
        ),
        onChanged: (_) => setState(() {}),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              _descCtrl.text.length < 10
                  ? '${_descCtrl.text.length} chars (${10 - _descCtrl.text.length} more needed)'
                  : '${_descCtrl.text.length} chars ✓',
              style: TextStyle(
                fontSize: 10,
                color: _descCtrl.text.length < 10
                    ? AppColors.amber
                    : AppColors.green,
              ),
            ),
          ],
        ),
      ),
      if (_errors['desc'] != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            _errors['desc']!,
            style: const TextStyle(color: AppColors.red, fontSize: 11),
          ),
        ),
      const SizedBox(height: 14),
      _FieldLabel('Priority *', error: _errors['priority']),
      const SizedBox(height: 6),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2.6,
        children: [
          _PriorityTile(
            value: 'CRITICAL',
            label: 'Critical',
            description: 'Immediate hazard / outage',
            color: AppColors.red,
            selected: _priority == 'CRITICAL',
            onTap: () => setState(() => _priority = 'CRITICAL'),
          ),
          _PriorityTile(
            value: 'HIGH',
            label: 'High',
            description: 'Production impact',
            color: AppColors.priorityHigh,
            selected: _priority == 'HIGH',
            onTap: () => setState(() => _priority = 'HIGH'),
          ),
          _PriorityTile(
            value: 'MEDIUM',
            label: 'Medium',
            description: 'Degraded performance',
            color: AppColors.priorityMedium,
            selected: _priority == 'MEDIUM',
            onTap: () => setState(() => _priority = 'MEDIUM'),
          ),
          _PriorityTile(
            value: 'LOW',
            label: 'Low',
            description: 'Non-urgent issue',
            color: AppColors.green,
            selected: _priority == 'LOW',
            onTap: () => setState(() => _priority = 'LOW'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildStep1(ComplaintProvider p) {
    return [
      _FieldLabel('Location *', error: _errors['location']),
      DropdownButtonFormField<LocationRef>(
        initialValue: _location,
        decoration: const InputDecoration(
          hintText: 'Select plant / area…',
          prefixIcon: Icon(Icons.place_outlined),
        ),
        items: [
          for (final l in p.locations)
            DropdownMenuItem(value: l, child: Text(l.name)),
        ],
        onChanged: (v) => setState(() => _location = v),
      ),
      const SizedBox(height: 14),
      _FieldLabel('Installation type *', error: _errors['type']),
      DropdownButtonFormField<InstallationTypeRef>(
        initialValue: _type,
        decoration: const InputDecoration(
          hintText: 'Select type…',
          prefixIcon: Icon(Icons.category_outlined),
        ),
        items: [
          for (final t in p.types)
            DropdownMenuItem(value: t, child: Text(t.name)),
        ],
        onChanged: (v) => setState(() => _type = v),
      ),
      const SizedBox(height: 14),
      _FieldLabel('Specific installation (optional)'),
      TextField(
        controller: _installCtrl,
        style: const TextStyle(color: AppColors.t1, fontSize: 14),
        decoration: const InputDecoration(
          hintText: 'e.g. T-1 (132/33kV, 20MVA), VS-Motor-3…',
        ),
      ),
      const SizedBox(height: 14),
      _FieldLabel('Estimated downtime (optional)'),
      DropdownButtonFormField<String>(
        initialValue: _downtime,
        decoration: const InputDecoration(
          hintText: 'Select if applicable…',
        ),
        items: const [
          DropdownMenuItem(
              value: 'Already on standby / not running',
              child: Text('Already on standby / not running')),
          DropdownMenuItem(value: '1–2 hours', child: Text('1–2 hours')),
          DropdownMenuItem(value: '4–8 hours', child: Text('4–8 hours')),
          DropdownMenuItem(value: '8–24 hours', child: Text('8–24 hours')),
          DropdownMenuItem(value: '1–3 days', child: Text('1–3 days')),
          DropdownMenuItem(
              value: 'More than 3 days', child: Text('More than 3 days')),
        ],
        onChanged: (v) => setState(() => _downtime = v),
      ),
    ];
  }

  List<Widget> _buildStep2() {
    return [
      const SectionLabel('Safety concern'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Is this a safety concern?',
                        style: TextStyle(
                          color: AppColors.t1,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Live conductors, flashover risk, fire hazard, etc.',
                        style: TextStyle(color: AppColors.t3, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _safety,
                  onChanged: (v) => setState(() => _safety = v),
                ),
              ],
            ),
            if (_safety) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _safetyCtrl,
                maxLines: 3,
                style: const TextStyle(color: AppColors.t1, fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      'Describe the hazard, required precautions, barricading…',
                  fillColor: AppColors.bg3,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: AppColors.red.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),
      const SectionLabel('Photos (optional)'),
      const SizedBox(height: 4),
      const Text(
        'Attach up to 5 photos of the fault.',
        style: TextStyle(color: AppColors.t3, fontSize: 11),
      ),
      const SizedBox(height: 10),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1,
        ),
        itemCount: _photos.length + (_photos.length < 5 ? 1 : 0),
        itemBuilder: (_, i) {
          if (i == _photos.length && _photos.length < 5) {
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _pickPhotos,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.bg3,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined,
                        color: AppColors.t3, size: 20),
                    SizedBox(height: 4),
                    Text('Add',
                        style: TextStyle(color: AppColors.t3, fontSize: 10)),
                  ],
                ),
              ),
            );
          }
          final file = _photos[i];
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(file, fit: BoxFit.cover),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 13),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ];
  }

  Future<void> _pickPhotos() async {
    final picked = await pickPhotos(context);
    if (picked.isEmpty) return;
    setState(() {
      for (final f in picked) {
        if (_photos.length < 5) _photos.add(f);
      }
    });
  }

  List<Widget> _buildStep3() {
    final rows = <List<String>>[
      ['Title', _titleCtrl.text.isEmpty ? '—' : _titleCtrl.text],
      ['Priority', _priority.isEmpty ? '—' : _priority],
      ['Location', _location?.name ?? '—'],
      ['Install Type', _type?.name ?? '—'],
      ['Installation', _installCtrl.text.isEmpty ? '—' : _installCtrl.text],
      ['Safety Concern', _safety ? 'YES ⚠' : 'No'],
      ['Photos', _photos.isEmpty ? 'None' : '${_photos.length} attached'],
    ];
    return [
      Container(
        decoration: BoxDecoration(
          color: AppColors.bg2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.bg3,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: const Row(
                children: [
                  SectionLabel('Review your complaint'),
                ],
              ),
            ),
            for (var i = 0; i < rows.length; i++)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  border: i < rows.length - 1
                      ? const Border(
                          bottom: BorderSide(color: AppColors.border),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        rows[i][0],
                        style: const TextStyle(
                          color: AppColors.t3,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        rows[i][1],
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: AppColors.t1,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (_descCtrl.text.isNotEmpty) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DESCRIPTION',
                style: TextStyle(
                  color: AppColors.t3,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _descCtrl.text,
                style: const TextStyle(
                  color: AppColors.t1,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: _submitting ? null : _submit,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: AppColors.orange,
        ),
        icon: _submitting
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send, size: 18),
        label: Text(_submitting ? 'Submitting…' : 'Submit Complaint'),
      ),
      const SizedBox(height: 8),
      const Center(
        child: Text(
          'A complaint number will be assigned automatically',
          style: TextStyle(color: AppColors.t3, fontSize: 11),
        ),
      ),
    ];
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.error});
  final String label;
  final String? error;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: error != null ? AppColors.red : AppColors.t2,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _PriorityTile extends StatelessWidget {
  const _PriorityTile({
    required this.value,
    required this.label,
    required this.description,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String value;
  final String label;
  final String description;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.13) : AppColors.bg3,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: selected ? color : AppColors.t2,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              description,
              style: const TextStyle(
                color: AppColors.t3,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.currentStep, required this.steps});
  final int currentStep;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.bg1,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            _StepCircle(
              index: i,
              label: steps[i],
              done: i < currentStep,
              active: i == currentStep,
            ),
            if (i < steps.length - 1)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(top: 13),
                  color: i < currentStep ? AppColors.green : AppColors.border,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.index,
    required this.label,
    required this.done,
    required this.active,
  });
  final int index;
  final String label;
  final bool done;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppColors.green
        : active
            ? AppColors.orange
            : AppColors.bg3;
    return SizedBox(
      width: 60,
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: done || active ? color : AppColors.border,
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: done
                ? const Icon(Icons.check, size: 13, color: Colors.white)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: active ? Colors.white : AppColors.t3,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? AppColors.orange : AppColors.t3,
              fontSize: 9,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
