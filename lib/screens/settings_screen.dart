import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/treatment.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();
  static const _iconOptions = [
    'caries',
    'extraction',
    'implant',
    'cleaning',
    'crown',
    'root',
    'whitening',
    'restoration',
    'prosthesis',
    'ortho',
    'guard',
    'xray',
    'scan',
    'generic',
  ];
  static const _colorOptions = [
    '0E7C7B',
    '2A9D8F',
    '3A86FF',
    '111111',
    '8338EC',
    'D90429',
    '8ECAE6',
    '6C757D',
    '6D597A',
    '355070',
    '4D908E',
    '7D8597',
    'ADB5BD',
  ];

  List<Treatment> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await _db.getTreatments(query: _searchController.text);
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  Future<void> _openTreatmentDialog({Treatment? treatment}) async {
    final nameController = TextEditingController(text: treatment?.name ?? '');
    final priceController = TextEditingController(
      text: treatment?.price.toStringAsFixed(2) ?? '',
    );
    String selectedColor = (treatment?.colorHex ?? _colorOptions.first).replaceAll('#', '').toUpperCase();
    if (!_colorOptions.contains(selectedColor)) {
      selectedColor = _colorOptions.first;
    }
    String selectedIcon = treatment?.iconKey ?? 'generic';
    if (!_iconOptions.contains(selectedIcon)) {
      selectedIcon = 'generic';
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text(treatment == null ? 'Nuevo tratamiento' : 'Editar tratamiento'),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio (€)'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Icono'),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _iconOptions
                          .map(
                            (iconKey) => ChoiceChip(
                              selected: selectedIcon == iconKey,
                              onSelected: (_) => setDialogState(() => selectedIcon = iconKey),
                              avatar: Icon(_iconData(iconKey), size: 16),
                              label: Text(_iconLabel(iconKey)),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text('Color'),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _colorOptions
                          .map(
                            (hex) => InkWell(
                              onTap: () => setDialogState(() => selectedColor = hex),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: _parseHex(hex),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selectedColor == hex
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.outlineVariant,
                                    width: selectedColor == hex ? 2 : 1,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: _parseHex(selectedColor),
                        child: Icon(_iconData(selectedIcon), color: Colors.white, size: 18),
                      ),
                      title: const Text('Vista previa'),
                      subtitle: Text(nameController.text.trim().isEmpty ? 'Tratamiento' : nameController.text.trim()),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Guardar')),
          ],
        );
      },
    );

    if (saved != true) return;

    final name = nameController.text.trim();
    final price = double.tryParse(priceController.text.replaceAll(',', '.'));
    if (name.isEmpty || price == null) return;

    final normalizedColor = selectedColor;
    final iconKey = selectedIcon == 'generic' ? null : selectedIcon;

    if (treatment == null) {
      await _db.insertTreatment(
        Treatment(
          name: name,
          price: price,
          colorHex: normalizedColor,
          iconKey: iconKey,
        ),
      );
    } else {
      await _db.updateTreatment(
        Treatment(
          id: treatment.id,
          name: name,
          price: price,
          colorHex: normalizedColor,
          iconKey: iconKey,
        ),
      );
    }

    await _load();
  }

  Future<void> _deleteTreatment(Treatment treatment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar tratamiento'),
        content: Text('¿Eliminar ${treatment.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );

    if (confirmed != true) return;

    await _db.deleteTreatment(treatment.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes · Tratamientos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const CircleAvatar(
                      child: Icon(Icons.medical_services_outlined),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Gestiona tus tratamientos', style: TextStyle(fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Text('Añade, edita o elimina precios, iconos y colores.'),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _openTreatmentDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Nuevo'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar tratamiento',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _load,
                ),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, index) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final item = _items[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _parseHex(item.colorHex) ?? Theme.of(context).colorScheme.primary,
                            child: Icon(_iconData(item.iconKey), color: Colors.white, size: 18),
                          ),
                          title: Text(item.name),
                          subtitle: Text(
                            '€${item.price.toStringAsFixed(2)} · color: ${item.colorHex ?? '-'} · icono: ${item.iconKey ?? '-'}',
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                onPressed: () => _openTreatmentDialog(treatment: item),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                onPressed: () => _deleteTreatment(item),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTreatmentDialog(),
        label: const Text('Nuevo tratamiento'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  String _iconLabel(String iconKey) {
    return switch (iconKey) {
      'caries' => 'Caries',
      'extraction' => 'Extracción',
      'implant' => 'Implante',
      'cleaning' => 'Limpieza',
      'crown' => 'Corona',
      'root' => 'Endodoncia',
      'whitening' => 'Blanqueo',
      'restoration' => 'Incrustación',
      'prosthesis' => 'Prótesis',
      'ortho' => 'Orto',
      'guard' => 'Férula',
      'xray' => 'Rx',
      'scan' => 'TAC',
      _ => 'Genérico',
    };
  }

  IconData _iconData(String? iconKey) {
    return switch (iconKey) {
      'caries' => Icons.circle,
      'extraction' => Icons.content_cut,
      'implant' => Icons.hardware,
      'cleaning' => Icons.cleaning_services,
      'crown' => Icons.workspace_premium,
      'root' => Icons.account_tree,
      'whitening' => Icons.brightness_5,
      'restoration' => Icons.build_circle,
      'prosthesis' => Icons.medical_services,
      'ortho' => Icons.straighten,
      'guard' => Icons.shield,
      'xray' => Icons.science,
      'scan' => Icons.document_scanner,
      _ => Icons.hexagon,
    };
  }

  Color? _parseHex(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cleaned = value.replaceAll('#', '').trim();
    if (cleaned.length != 6) return null;
    final hex = int.tryParse(cleaned, radix: 16);
    if (hex == null) return null;
    return Color(0xFF000000 | hex);
  }
}
