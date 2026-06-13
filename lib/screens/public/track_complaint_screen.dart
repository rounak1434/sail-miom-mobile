import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/complaint_provider.dart';

/// Public "Track Complaint" — no login. A civilian enters their complaint
/// number + the phone they filed under and sees the current status + timeline.
class TrackComplaintScreen extends StatefulWidget {
  const TrackComplaintScreen({super.key});
  @override
  State<TrackComplaintScreen> createState() => _TrackComplaintScreenState();
}

class _TrackComplaintScreenState extends State<TrackComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numberCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _numberCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    final provider = context.read<ComplaintProvider>();
    final data = await provider.trackComplaint(
      complaintNumber: _numberCtrl.text,
      phone: _phoneCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _result = data;
      _error = data == null ? (provider.error ?? 'Complaint not found') : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg1,
      appBar: AppBar(
        backgroundColor: AppColors.bg1,
        elevation: 0,
        foregroundColor: AppColors.t1,
        title: const Text('Track Complaint', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter your complaint number and the phone number you used when filing it.',
                style: TextStyle(color: AppColors.t3, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 16),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    _field(_numberCtrl, 'Complaint Number (e.g. MIOM-2026-000001)',
                        textCap: TextCapitalization.characters,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Complaint number is required' : null),
                    _field(_phoneCtrl, 'Mobile Number',
                        keyboardType: TextInputType.phone,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => (v == null || v.trim().length < 10) ? 'Enter a valid phone' : null),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _search,
                        icon: _loading
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.search, size: 18),
                        label: Text(_loading ? 'Searching…' : 'Search'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.orange,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) _errorBox(_error!),
              if (_result != null) _results(_result!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBox(String msg) => Container(
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.red.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.red.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.red, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: const TextStyle(color: AppColors.t1, fontSize: 13, height: 1.4))),
          ],
        ),
      );

  Widget _results(Map<String, dynamic> r) {
    final status = (r['status'] ?? 'OPEN').toString();
    final created = _fmt(r['createdAt']);
    final updated = _fmt(r['updatedAt']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 22),
        // Header card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bg2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      (r['complaintNumber'] ?? '').toString(),
                      style: const TextStyle(color: AppColors.t1, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                    ),
                  ),
                  _statusChip(status),
                ],
              ),
              const SizedBox(height: 6),
              Text((r['title'] ?? '').toString(), style: const TextStyle(color: AppColors.t2, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _detailGrid([
          ('Priority', (r['priority'] ?? '—').toString()),
          ('Category', (r['category'] ?? '—').toString()),
          ('Created', created),
          ('Last Updated', updated),
          ('Assigned Role', (r['assignedRole'] ?? 'Not assigned').toString()),
          ('Assigned User', (r['assignedUser'] ?? 'Not assigned').toString()),
        ]),
        if ((r['description'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 16),
          _label('Description'),
          Text((r['description']).toString(), style: const TextStyle(color: AppColors.t2, fontSize: 13, height: 1.5)),
        ],
        const SizedBox(height: 20),
        _label('Progress'),
        const SizedBox(height: 6),
        _timeline(status, r['assignedUser'] != null),
      ],
    );
  }

  // 5-stage checklist derived from the current status.
  Widget _timeline(String status, bool assigned) {
    final s = status.toUpperCase();
    final inProgress = s == 'IN_PROGRESS' || s == 'RESOLVED' || s == 'CLOSED';
    final resolved = s == 'RESOLVED' || s == 'CLOSED';
    final closed = s == 'CLOSED';
    final steps = <(String, bool)>[
      ('Complaint Submitted', true),
      ('Assigned', assigned || inProgress),
      ('Work Started', inProgress),
      ('Resolved', resolved),
      ('Closed', closed),
    ];
    return Column(
      children: List.generate(steps.length, (i) {
        final (label, done) = steps[i];
        final last = i == steps.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: done ? AppColors.green : AppColors.t3, size: 22),
                if (!last)
                  Container(width: 2, height: 26, color: done ? AppColors.green.withValues(alpha: 0.5) : AppColors.border),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(label,
                  style: TextStyle(
                    color: done ? AppColors.t1 : AppColors.t3,
                    fontSize: 14,
                    fontWeight: done ? FontWeight.w600 : FontWeight.w400,
                  )),
            ),
          ],
        );
      }),
    );
  }

  Widget _detailGrid(List<(String, String)> items) => Wrap(
        runSpacing: 14,
        children: items
            .map((e) => SizedBox(
                  width: (MediaQuery.of(context).size.width - 40) / 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.$1.toUpperCase(),
                          style: const TextStyle(color: AppColors.t3, fontSize: 10, letterSpacing: 0.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(e.$2, style: const TextStyle(color: AppColors.t1, fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ))
            .toList(),
      );

  Widget _statusChip(String status) {
    Color c;
    switch (status.toUpperCase()) {
      case 'RESOLVED':
      case 'CLOSED':
        c = AppColors.green;
        break;
      case 'IN_PROGRESS':
        c = AppColors.orange;
        break;
      default:
        c = AppColors.blue;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Text(status.replaceAll('_', ' '),
          style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(color: AppColors.t1, fontSize: 14, fontWeight: FontWeight.w600)),
      );

  String _fmt(dynamic iso) {
    if (iso == null) return '—';
    try {
      return DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(iso.toString()).toLocal());
    } catch (_) {
      return iso.toString();
    }
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType? keyboardType,
    TextCapitalization textCap = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: keyboardType,
        textCapitalization: textCap,
        inputFormatters: inputFormatters,
        validator: validator,
        style: const TextStyle(color: AppColors.t1, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.t3, fontSize: 13),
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
