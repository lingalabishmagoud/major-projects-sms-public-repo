import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:shared/src/repositories/admin_repository_grades.dart';

/// Full-screen page to create and manage JNTU-style Regulations
/// e.g. R22, R18, R27 — with custom marks per component
class RegulationEditorPage extends ConsumerStatefulWidget {
  const RegulationEditorPage({super.key});

  @override
  ConsumerState<RegulationEditorPage> createState() =>
      _RegulationEditorPageState();
}

class _RegulationEditorPageState extends ConsumerState<RegulationEditorPage> {
  bool _isLoading = true;
  List<Regulation> _regulations = [];

  @override
  void initState() {
    super.initState();
    _loadRegulations();
  }

  Future<void> _loadRegulations() async {
    setState(() => _isLoading = true);
    final repo = ref.read(adminRepositoryProvider);
    _regulations = await repo.getRegulations();
    if (mounted) setState(() => _isLoading = false);
  }

  void _showCreateDialog({Regulation? seed, Regulation? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? (seed != null ? '${seed.name}-copy' : ''));
    final descCtrl = TextEditingController(text: existing?.description ?? (seed?.description ?? ''));
    String? seedRegulation = existing?.name ?? (seed?.name ?? 'R22');

    // Component marks controllers per exam type
    // We build from hardcoded schema or from seed's config
    final Map<String, Map<String, TextEditingController>> controllers = {};
    for (final examKey in JNTUGradingSchema.examTypeLabels.keys) {
      controllers[examKey] = {};
      // Resolve components from seed regulation or default schema
      JNTUExamSchema? schema;
      if (existing != null) {
        schema = existing.getExamSchema(examKey);
      } else if (seed != null) {
        schema = seed.getExamSchema(examKey);
      }
      schema ??= JNTUGradingSchema.getSchema(
        seedRegulation ?? 'R22', examKey);
      if (schema == null) continue;
      for (final c in schema.components) {
        controllers[examKey]![c.key] =
            TextEditingController(text: c.maxMarks.toInt().toString());
      }
    }

    showDialog(
      context: context,
      builder: (ctx) {
        bool isSaving = false;
        String activeTab = 'mid';
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            final schema = JNTUGradingSchema.getSchema(
                seedRegulation ?? 'R22', activeTab);
            if (schema == null) return const SizedBox.shrink();

            double computedTotal() {
              return schema.components.fold(0.0, (sum, c) {
                return sum +
                    (double.tryParse(
                            controllers[activeTab]?[c.key]?.text ?? '') ??
                        0);
              });
            }

            return AlertDialog(
              backgroundColor: const Color(0xFF1A1A2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                    color: AppTheme.adminPrimary.withOpacity(0.4)),
              ),
              insetPadding: const EdgeInsets.all(16),
              title: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: AppTheme.adminPrimary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.rule,
                      color: AppTheme.adminPrimary, size: 20),
                ),
                const SizedBox(width: 10),
                Text(existing != null ? 'Edit Regulation' : 'Create Regulation',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              ]),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Regulation name
                      TextField(
                        controller: nameCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                            'Regulation Name (e.g. R22, R27, R30)'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: descCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration('Description (optional)'),
                      ),
                      const SizedBox(height: 16),
                      // Seed from existing regulation
                      const Text('Load defaults from',
                          style: TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Row(
                        children: JNTUGradingSchema.regulations.map((r) {
                          final sel = seedRegulation == r;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setDlg(() => seedRegulation = r);
                                // Reload component marks from chosen regulation
                                for (final ek in JNTUGradingSchema
                                    .examTypeLabels.keys) {
                                  final s =
                                      JNTUGradingSchema.getSchema(r, ek);
                                  if (s == null) continue;
                                  for (final c in s.components) {
                                    controllers[ek]?[c.key]?.text =
                                        c.maxMarks.toInt().toString();
                                  }
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? AppTheme.adminPrimary
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(r,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: sel
                                            ? Colors.white
                                            : Colors.white54,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      // Exam type tabs
                      const Text('Component Marks per Exam Type',
                          style: TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: JNTUGradingSchema.examTypeLabels.entries
                              .map((e) {
                            final sel = activeTab == e.key;
                            return GestureDetector(
                              onTap: () =>
                                  setDlg(() => activeTab = e.key),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? _examTypeColor(e.key)
                                          .withOpacity(0.2)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: sel
                                          ? _examTypeColor(e.key)
                                          : Colors.transparent),
                                ),
                                child: Text(
                                    e.value.split(' ').first,
                                    style: TextStyle(
                                        color: sel
                                            ? _examTypeColor(e.key)
                                            : Colors.white54,
                                        fontSize: 12,
                                        fontWeight: sel
                                            ? FontWeight.bold
                                            : FontWeight.normal)),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Component mark fields for active tab
                      ...schema.components.map((c) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(c.label,
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13)),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 80,
                                child: TextField(
                                  controller:
                                      controllers[activeTab]?[c.key],
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold),
                                  onChanged: (_) => setDlg(() {}),
                                  decoration: InputDecoration(
                                    suffixText: 'marks',
                                    suffixStyle: const TextStyle(
                                        color: Colors.white38, fontSize: 10),
                                    filled: true,
                                    fillColor: Colors.white.withOpacity(0.06),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        borderSide: BorderSide.none),
                                    focusedBorder: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                            color: _examTypeColor(activeTab))),
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 10),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      // Total
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _examTypeColor(activeTab).withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: _examTypeColor(activeTab)
                                  .withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Marks',
                                style: TextStyle(
                                    color: Colors.white54,
                                    fontWeight: FontWeight.w600)),
                            Text('${computedTotal().toInt()} marks',
                                style: TextStyle(
                                    color: _examTypeColor(activeTab),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.white54))),
                GradientButton(
                  text: isSaving ? 'Saving...' : (existing != null ? 'Save Changes' : 'Create Regulation'),
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Enter a name')));
                      return;
                    }
                    setDlg(() => isSaving = true);
                    try {
                      // Build config from all exam type controllers
                      final config = <String, dynamic>{};
                      for (final ek in JNTUGradingSchema.examTypeLabels.keys) {
                        final s = JNTUGradingSchema.getSchema(
                            seedRegulation ?? 'R22', ek);
                        if (s == null) continue;
                        final comps = s.components.map((c) {
                          final val = double.tryParse(
                                  controllers[ek]?[c.key]?.text ?? '') ??
                              c.maxMarks;
                          return {
                            'key': c.key,
                            'label': c.label,
                            'maxMarks': val,
                          };
                        }).toList();
                        final total = comps.fold<double>(
                            0, (sum, c) => sum + (c['maxMarks'] as double));
                        config[ek] = {
                          'totalMarks': total,
                          'components': comps,
                        };
                      }
                      if (existing != null) {
                        await ref
                            .read(adminRepositoryProvider)
                            .updateRegulation(
                              regulationId: existing.id,
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              config: config,
                            );
                      } else {
                        await ref
                            .read(adminRepositoryProvider)
                            .createRegulation(
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              config: config,
                            );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadRegulations();
                    } catch (e) {
                      setDlg(() => isSaving = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  gradient: AppTheme.adminGradient,
                  isLoading: isSaving,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _examTypeColor(String key) {
    switch (key) {
      case 'mid': return Colors.blue;
      case 'internal_lab': return Colors.green;
      case 'external_lab': return Colors.orange;
      case 'semester': return Colors.purple;
      default: return Colors.grey;
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      border:
          OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.adminPrimary)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Regulation Manager',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppTheme.adminPrimary),
            tooltip: 'New Regulation',
            onPressed: () => _showCreateDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.adminPrimary))
          : _regulations.isEmpty
              ? _buildEmpty()
              : _buildList(),
    );
  }

  void _deleteRegulation(Regulation reg) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Delete Regulation', style: TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to delete ${reg.name}?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await ref.read(adminRepositoryProvider).deleteRegulation(reg.id);
      } catch (_) {}
      _loadRegulations();
    }
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_balance, size: 72, color: Colors.white.withOpacity(0.15)),
          const SizedBox(height: 16),
          const Text('No regulations yet',
              style: TextStyle(color: Colors.white38, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Create R22, R18, or any future regulation\nwith custom marks per component.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white24, fontSize: 13)),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Create First Regulation',
            onPressed: () => _showCreateDialog(),
            gradient: AppTheme.adminGradient,
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _loadRegulations,
      color: AppTheme.adminPrimary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _regulations.length,
        itemBuilder: (_, i) {
          final reg = _regulations[i];
          final schemas = reg.allSchemas;
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            child: GlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: AppTheme.adminGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(reg.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(reg.description.isEmpty ? 'Custom regulation' : reg.description,
                            style: const TextStyle(color: Colors.white54, fontSize: 13)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.white70, size: 18),
                        tooltip: 'Edit',
                        onPressed: () => _showCreateDialog(existing: reg),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, color: Colors.white38, size: 18),
                        tooltip: 'Clone',
                        onPressed: () => _showCreateDialog(seed: reg),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                        tooltip: 'Delete',
                        onPressed: () => _deleteRegulation(reg),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: schemas.entries.map((e) {
                      final color = _examTypeColor(e.key);
                      final label = JNTUGradingSchema.examTypeLabels[e.key] ?? e.key;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: color.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label.split(' ').take(3).join(' '),
                                style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                            Text('${e.value.totalMarks.toInt()} marks · ${e.value.components.length} components',
                                style: const TextStyle(color: Colors.white38, fontSize: 9)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
