import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

class AdminBannersPage extends ConsumerStatefulWidget {
  const AdminBannersPage({super.key});

  @override
  ConsumerState<AdminBannersPage> createState() => _AdminBannersPageState();
}

class _AdminBannersPageState extends ConsumerState<AdminBannersPage> {
  final _headCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _linkTextCtrl = TextEditingController();
  
  Color _bgColor = const Color(0xFF0D47A1);
  Color _fgColor = Colors.white;

  final List<Color> _presetColors = [
    Colors.white, Colors.black, const Color(0xFF0D47A1), Colors.redAccent, Colors.pinkAccent, 
    Colors.orangeAccent, Colors.green, Colors.purpleAccent, Colors.teal
  ];

  bool _isSaving = false;
  Map<String, dynamic>? _existingBanner;

  @override
  void initState() {
    super.initState();
    _loadCurrentBanner();
  }

  Future<void> _loadCurrentBanner() async {
    final svc = ref.read(adminBannerServiceProvider);
    try {
      final bs = await svc.getAllBanners(); // just getting all for simplicity, or the active
      if (bs.isNotEmpty) {
        _existingBanner = bs.first;
        _headCtrl.text = _existingBanner!['heading'] ?? '';
        _tagCtrl.text = _existingBanner!['tagline'] ?? '';
        _urlCtrl.text = _existingBanner!['url'] ?? '';
        _linkTextCtrl.text = _existingBanner!['link_text'] ?? '';
        
        final bgStr = _existingBanner!['bg_color'] ?? '';
        if (bgStr.isNotEmpty) _bgColor = Color(int.parse(bgStr.replaceFirst('#', '0xFF')));
        final fgStr = _existingBanner!['font_color'] ?? '';
        if (fgStr.isNotEmpty) _fgColor = Color(int.parse(fgStr.replaceFirst('#', '0xFF')));
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _saveBanner() async {
    if (_headCtrl.text.isEmpty || _urlCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Heading and URL are required.')));
      return;
    }
    setState(() => _isSaving = true);
    
    final bgHex = '#${_bgColor.value.toRadixString(16).padLeft(8, '0').substring(2)}';
    final fgHex = '#${_fgColor.value.toRadixString(16).padLeft(8, '0').substring(2)}';

    final data = {
      'heading': _headCtrl.text.trim(),
      'tagline': _tagCtrl.text.trim(),
      'url': _urlCtrl.text.trim(),
      'link_text': _linkTextCtrl.text.trim(),
      'bg_color': bgHex,
      'font_color': fgHex,
      'is_active': true, 
    };

    try {
      final svc = ref.read(adminBannerServiceProvider);
      await svc.createOrUpdateBanner(id: _existingBanner?['\$id'], data: data);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Banner saved successfully.'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save banner.'), backgroundColor: Colors.redAccent));
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _disableBanner() async {
    if (_existingBanner == null) return;
    setState(() => _isSaving = true);
    try {
      final svc = ref.read(adminBannerServiceProvider);
      await svc.toggleBannerActive(_existingBanner!['\$id'], false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Banner deactivated.'), backgroundColor: Colors.orange));
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _pickBgColor() {
    _showColorPicker((c) => setState(() => _bgColor = c), _bgColor);
  }

  void _pickFgColor() {
    _showColorPicker((c) => setState(() => _fgColor = c), _fgColor);
  }

  void _showColorPicker(Function(Color) onSelect, Color current) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F2A1E),
        title: const Text('Pick Color', style: TextStyle(color: Colors.white)),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _presetColors.map((c) => GestureDetector(
            onTap: () { onSelect(c); Navigator.pop(ctx); },
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: Colors.white24, width: 2)),
            ),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('LIVE PREVIEW', style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1)),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _bgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: _bgColor.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: _fgColor.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                        child: Text('NEW', style: TextStyle(color: _fgColor, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      _headCtrl.text.isEmpty ? 'Banner Heading' : _headCtrl.text,
                      style: TextStyle(color: _fgColor, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    if (_tagCtrl.text.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _tagCtrl.text,
                        style: TextStyle(color: _fgColor.withOpacity(0.8), fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          _linkTextCtrl.text.isEmpty ? 'Click Here' : _linkTextCtrl.text,
                          style: TextStyle(color: _fgColor, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, color: _fgColor, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.campaign_rounded, color: _fgColor.withOpacity(0.5), size: 60),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        _buildPreview(),
                        const SizedBox(height: 32),
                        GlassContainer(
                          padding: const EdgeInsets.all(24),
                          borderRadius: BorderRadius.circular(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTextField('Heading', _headCtrl, Icons.title, onChanged: (_) => setState((){})),
                              const SizedBox(height: 16),
                              _buildTextField('Tagline (Optional)', _tagCtrl, Icons.subtitles, onChanged: (_) => setState((){})),
                              const SizedBox(height: 16),
                              _buildTextField('Destination URL', _urlCtrl, Icons.link, hintText: 'https://...'),
                              const SizedBox(height: 16),
                              _buildTextField('Link Text', _linkTextCtrl, Icons.text_fields, hintText: 'e.g. Check Results', onChanged: (_) => setState((){})),
                              const SizedBox(height: 24),
                              Row(
                                children: [
                                  Expanded(child: _colorPickerBtn('Background Color', _bgColor, _pickBgColor)),
                                  const SizedBox(width: 16),
                                  Expanded(child: _colorPickerBtn('Text Color', _fgColor, _pickFgColor)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                        SpringButton(
                          onTap: _isSaving ? null : _saveBanner,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: AppTheme.neonCyan,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: AppTheme.neonCyan.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                            ),
                            child: Center(
                              child: _isSaving
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                : const Text('Publish Banner', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                        if (_existingBanner != null && _existingBanner!['is_active'] == true) ...[
                          const SizedBox(height: 16),
                          SpringButton(
                            onTap: _isSaving ? null : _disableBanner,
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                              ),
                              child: const Text('Deactivate Banner', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorPickerBtn(String label, Color color, VoidCallback onTap) {
    return SpringButton(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Container(width: 24, height: 24, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white54))),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SpringButton(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back, color: Colors.white)),
          const SizedBox(width: 16),
          Text('EDIT BANNER', style: AppTheme.titleLarge),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {String? hintText, void Function(String)? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            onChanged: onChanged,
            decoration: InputDecoration(
              icon: Icon(icon, color: Colors.white54, size: 20),
              hintText: hintText,
              hintStyle: const TextStyle(color: Colors.white24),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
