import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../models/estimate.dart';
import 'estimate_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  final VoidCallback onRefreshParent;

  const HistoryScreen({super.key, required this.onRefreshParent});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _db = DatabaseHelper.instance;
  final _patientFilterController = TextEditingController();
  final _doctorFilterController = TextEditingController();

  bool _loading = true;
  List<EstimateSummary> _items = [];
  String _orderBy = 'fecha';
  bool _descending = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _patientFilterController.dispose();
    _doctorFilterController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await _db.getEstimates(
      patientFilter: _patientFilterController.text,
      doctorFilter: _doctorFilterController.text,
      orderBy: _orderBy,
      descending: _descending,
    );
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(locale: 'es_ES', symbol: '€');
    final date = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Historial completo')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _patientFilterController,
                        decoration: InputDecoration(
                          hintText: 'Filtrar por paciente',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _load,
                          ),
                        ),
                        onSubmitted: (_) => _load(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _doctorFilterController,
                        decoration: InputDecoration(
                          hintText: 'Filtrar por doctor',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _load,
                          ),
                        ),
                        onSubmitted: (_) => _load(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _orderBy,
                        items: const [
                          DropdownMenuItem(value: 'fecha', child: Text('Ordenar por fecha')),
                          DropdownMenuItem(value: 'paciente', child: Text('Ordenar por paciente')),
                          DropdownMenuItem(value: 'doctor', child: Text('Ordenar por doctor')),
                          DropdownMenuItem(value: 'total', child: Text('Ordenar por total')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _orderBy = value);
                          _load();
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _descending = !_descending);
                        _load();
                      },
                      icon: Icon(_descending ? Icons.south : Icons.north),
                      label: Text(_descending ? 'Desc' : 'Asc'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(child: Text('No se encontraron presupuestos.'))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        itemCount: _items.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final item = _items[index];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
                              title: Text(item.patientName),
                              subtitle: Text(
                                '${date.format(item.date)}\nDoctor: ${item.doctorName ?? 'Sin asignar'}',
                              ),
                              isThreeLine: true,
                              trailing: Text(
                                money.format(item.total),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => EstimateDetailScreen(estimateId: item.id),
                                  ),
                                );
                                await _load();
                                widget.onRefreshParent();
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
