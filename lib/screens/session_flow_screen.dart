import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/doctor.dart';
import '../models/patient.dart';

class SessionSelection {
  final Doctor doctor;
  final Patient patient;

  const SessionSelection({required this.doctor, required this.patient});
}

class SessionFlowScreen extends StatefulWidget {
  final Widget Function(SessionSelection selection) onSessionReady;

  const SessionFlowScreen({super.key, required this.onSessionReady});

  @override
  State<SessionFlowScreen> createState() => _SessionFlowScreenState();
}

class _SessionFlowScreenState extends State<SessionFlowScreen> {
  final _db = DatabaseHelper.instance;
  final _newDoctorController = TextEditingController();
  final _newPatientController = TextEditingController();
  final _patientSearchController = TextEditingController();

  List<Doctor> _doctors = [];
  List<Patient> _patients = [];

  int? _selectedDoctorId;
  int? _selectedPatientId;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    _newDoctorController.dispose();
    _newPatientController.dispose();
    _patientSearchController.dispose();
    super.dispose();
  }

  List<Patient> get _filteredPatients {
    final query = _patientSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return _patients;
    return _patients.where((p) => p.name.toLowerCase().contains(query)).toList();
  }

  void _onPatientSearchChanged(String _) {
    final visible = _filteredPatients;
    final selectedStillVisible = visible.any((p) => p.id == _selectedPatientId);
    setState(() {
      if (!selectedStillVisible) {
        _selectedPatientId = visible.isNotEmpty ? visible.first.id : null;
      }
    });
  }

  Future<void> _loadDoctors() async {
    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });
      await _db.ensureDefaults();
      final doctors = await _db.getDoctors();
      setState(() {
        _doctors = doctors;
        _selectedDoctorId ??= doctors.isNotEmpty ? doctors.first.id : null;
      });
      await _loadPatients();
    } catch (e) {
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _loadPatients() async {
    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });
      final patients = await _db.getPatients(doctorId: _selectedDoctorId);
      final selectedStillExists = patients.any((p) => p.id == _selectedPatientId);
      setState(() {
        _patients = patients;
        _selectedPatientId = selectedStillExists
            ? _selectedPatientId
            : (patients.isNotEmpty ? patients.first.id : null);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _createDoctor() async {
    final name = _newDoctorController.text.trim();
    if (name.isEmpty) return;
    final id = await _db.insertDoctor(Doctor(name: name));
    _newDoctorController.clear();

    final doctors = await _db.getDoctors();
    setState(() {
      _doctors = doctors;
      _selectedDoctorId = id;
    });
    await _loadPatients();
  }

  Future<void> _createPatient() async {
    final name = _newPatientController.text.trim();
    if (name.isEmpty || _selectedDoctorId == null) return;

    final id = await _db.insertPatient(
      Patient(name: name),
      doctorId: _selectedDoctorId,
    );
    _newPatientController.clear();

    final patients = await _db.getPatients(doctorId: _selectedDoctorId);
    setState(() {
      _patientSearchController.clear();
      _patients = patients;
      _selectedPatientId = id;
    });
  }

  void _continue() {
    final doctor = _doctors.where((d) => d.id == _selectedDoctorId).firstOrNull;
    final patient = _patients.where((p) => p.id == _selectedPatientId).firstOrNull;
    if (doctor == null || patient == null) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.onSessionReady(
          SessionSelection(doctor: doctor, patient: patient),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredPatients = _filteredPatients;

    return Scaffold(
      appBar: AppBar(title: const Text('Inicio de sesión clínica')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 34),
                        const SizedBox(height: 8),
                        const Text('No se pudo cargar la sesión clínica.'),
                        const SizedBox(height: 6),
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _loadDoctors,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('1) Doctor', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              initialValue: _selectedDoctorId,
                              items: _doctors
                                  .map((d) => DropdownMenuItem<int>(value: d.id, child: Text(d.name)))
                                  .toList(),
                              onChanged: (value) async {
                                setState(() => _selectedDoctorId = value);
                                await _loadPatients();
                              },
                              decoration: const InputDecoration(
                                labelText: 'Seleccionar doctor',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _newDoctorController,
                                    decoration: const InputDecoration(
                                      labelText: 'Nuevo doctor',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(onPressed: _createDoctor, child: const Text('Crear')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('2) Paciente', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _patientSearchController,
                              onChanged: _onPatientSearchChanged,
                              decoration: const InputDecoration(
                                labelText: 'Buscar paciente',
                                hintText: 'Escribe nombre o apellidos',
                                prefixIcon: Icon(Icons.search),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              initialValue: filteredPatients.any((p) => p.id == _selectedPatientId)
                                  ? _selectedPatientId
                                  : null,
                              items: filteredPatients
                                  .map((p) => DropdownMenuItem<int>(value: p.id, child: Text(p.name)))
                                  .toList(),
                              onChanged: (value) => setState(() => _selectedPatientId = value),
                              decoration: const InputDecoration(
                                labelText: 'Seleccionar paciente',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            if (filteredPatients.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text('No hay pacientes que coincidan con la búsqueda.'),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _newPatientController,
                                    decoration: const InputDecoration(
                                      labelText: 'Nuevo paciente',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(onPressed: _createPatient, child: const Text('Crear')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _selectedDoctorId != null && _selectedPatientId != null ? _continue : null,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Entrar a pantalla principal'),
                    ),
                  ],
                ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
