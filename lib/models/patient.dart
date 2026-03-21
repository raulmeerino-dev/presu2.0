class Patient {
  final int? id;
  final String name;

  const Patient({this.id, required this.name});

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'nombre': name,
    };
  }

  factory Patient.fromMap(Map<String, Object?> map) {
    return Patient(
      id: map['id'] as int?,
      name: map['nombre'] as String,
    );
  }
}
