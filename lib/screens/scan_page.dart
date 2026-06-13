import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/ocr_service.dart';
import '../services/api_service.dart';

enum ScanMode { id, face }

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  ScanMode _mode = ScanMode.id;
  bool _processing = false;
  String? _resultPreview;

  String _countryCode = 'ES';
  List<Map<String, String>> _countries = [
    {'code': 'ES', 'name': 'España'},
  ];
  final TextEditingController _countryController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _loadSavedCountry();
    await _loadCountries();
  }

  Future<void> _loadSavedCountry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('selected_country');
      if (saved != null && saved.isNotEmpty) {
        setState(() {
          _countryCode = saved;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveCountryCode(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_country', code);
    } catch (_) {}
  }

  Future<void> _loadCountries() async {
    try {
      final list = await ApiService.fetchAvailableCountries();
      if (list != null && list.isNotEmpty) {
        setState(() {
          _countries = list;
          if (!_countries.any((c) => c['code'] == _countryCode)) {
            _countryCode = _countries.first['code']!;
          }
          final sel = _countries.firstWhere(
            (c) => c['code'] == _countryCode,
            orElse: () => _countries.first,
          );
          _countryController.text = sel['name'] ?? _countryCode;
        });
      }
    } catch (_) {}
  }

  Future<void> _scanDocument() async {
    setState(() {
      _processing = true;
      _resultPreview = null;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return setState(() => _processing = false);

      final bytes = await photo.readAsBytes();
      final tmpPath = photo.path;

      final Map<String, dynamic> extracted = await OcrService.processImage(
        bytes: bytes,
        path: tmpPath,
        mode: _mode,
        countryCode: _countryCode,
      );
      final resp = await ApiService.sendScanResult(extracted);

      setState(() {
        _resultPreview = jsonEncode({
          'extracted': extracted,
          'apiResponse': resp,
        });
      });

      try {
        final f = File(tmpPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    } catch (e) {
      setState(() => _resultPreview = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  Future<void> _scanFaces() async {
    setState(() {
      _processing = true;
      _resultPreview = null;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return setState(() => _processing = false);

      final bytes = await photo.readAsBytes();
      final tmpPath = photo.path;

      final Map<String, dynamic> faces = await OcrService.processImage(
        bytes: bytes,
        path: tmpPath,
        mode: ScanMode.face,
        countryCode: _countryCode,
      );
      final resp = await ApiService.sendScanResult(faces);

      setState(() {
        _resultPreview = jsonEncode({'faces': faces, 'apiResponse': resp});
      });

      try {
        final f = File(tmpPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    } catch (e) {
      setState(() => _resultPreview = 'Error: $e');
    } finally {
      setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // Paleta refinada: azul suave con acento cálido
    final Color primaryStart = const Color(0xFF4F93E6); // azul medio
    final Color primaryEnd = const Color(0xFF7BDFF6); // azul claro
    final Color accentColor = const Color(0xFFFFB74D); // acento cálido (ámbar)
    final TextStyle textOnWhite = TextStyle(color: primaryStart);
    final TextStyle subtitleOnWhite = TextStyle(
      color: primaryStart.withOpacity(0.85),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Escanear',
              style: TextStyle(
                fontSize: 18,
                color: Colors.black87,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Selecciona modo y país',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Segmented mode selector
              ToggleButtons(
                isSelected: [_mode == ScanMode.id, _mode == ScanMode.face],
                onPressed: (index) => setState(() {
                  _mode = index == 0 ? ScanMode.id : ScanMode.face;
                }),
                borderRadius: BorderRadius.circular(12),
                selectedColor: Colors.white,
                color: primaryStart,
                fillColor: primaryStart.withOpacity(0.95),
                constraints: const BoxConstraints(minHeight: 44, minWidth: 140),
                children: const [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.credit_card_rounded),
                      SizedBox(width: 8),
                      Text('Documento'),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.face_rounded),
                      SizedBox(width: 8),
                      Text('Rostro'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Country dropdown
              DropdownButtonFormField<String>(
                initialValue: _countryCode,
                decoration: InputDecoration(
                  labelText: 'País',
                  labelStyle: textOnWhite,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: _countries.map((c) {
                  final code = c['code'] ?? '';
                  final name = c['name'] ?? code;
                  return DropdownMenuItem(
                    value: code,
                    child: Text(name, style: textOnWhite),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _countryCode = val;
                    final sel = _countries.firstWhere(
                      (c) => c['code'] == val,
                      orElse: () => {'name': val},
                    );
                    _countryController.text = sel['name'] ?? val;
                  });
                  _saveCountryCode(val);
                  ApiService.syncCountryPreference(val).then((res) {
                    if (!mounted) return;
                    final msg = (res['error'] != null)
                        ? 'Sincronización fallida'
                        : 'Preferencia sincronizada';
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(msg)));
                  });
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Preferencia usada para parseo y validación',
                style: subtitleOnWhite.copyWith(fontSize: 12),
              ),

              const SizedBox(height: 18),

              // Main card
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 1.0, end: _processing ? 0.96 : 1.0),
                        duration: const Duration(milliseconds: 300),
                        builder: (context, scale, child) {
                          return Transform.scale(scale: scale, child: child);
                        },
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: CircleAvatar(
                            key: ValueKey(_mode),
                            radius: 48,
                            backgroundColor: _mode == ScanMode.face
                                ? primaryEnd
                                : primaryStart,
                            child: Icon(
                              _mode == ScanMode.face
                                  ? Icons.face_rounded
                                  : Icons.document_scanner_rounded,
                              size: 48,
                              color: Colors.white.withOpacity(0.95),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _mode == ScanMode.face
                              ? 'Alinea tu rostro'
                              : 'Alinea el documento',
                          key: ValueKey(_mode),
                          style: textOnWhite.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _processing ? null : _scanDocument,
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: Text(
                                _processing
                                    ? 'Escaneando...'
                                    : (_mode == ScanMode.face
                                          ? 'Capturar rostro'
                                          : 'Capturar documento'),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryStart,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: _processing ? null : _scanFaces,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: primaryEnd),
                            ),
                            child: Icon(
                              Icons.photo_library_outlined,
                              color: primaryEnd,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _resultPreview != null ? 1.0 : 0.0,
                child: _resultPreview != null
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _resultPreview!,
                          style: const TextStyle(fontSize: 12),
                          maxLines: 6,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
      // Floating processing indicator
      floatingActionButton: _processing
          ? FloatingActionButton(
              onPressed: () {},
              backgroundColor: primaryStart,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              ),
            )
          : null,
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? Colors.white10 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(subtitle, style: TextStyle(color: Colors.grey.shade400)),
          ],
        ),
      ),
    );
  }
}
