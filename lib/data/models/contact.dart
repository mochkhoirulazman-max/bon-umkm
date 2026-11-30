enum ContactType {
  pelanggan('PELANGGAN', 'Pelanggan'),
  supplier('SUPPLIER', 'Supplier'),
  keduanya('KEDUANYA', 'Pelanggan & Supplier');

  const ContactType(this.code, this.label);

  final String code;
  final String label;

  static ContactType fromCode(String code) {
    return ContactType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => ContactType.pelanggan,
    );
  }
}

class Contact {
  const Contact({
    required this.id,
    required this.businessId,
    required this.nama,
    this.noWa = '',
    this.tipe = ContactType.pelanggan,
    this.catatan = '',
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String nama;
  final String noWa;
  final ContactType tipe;
  final String catatan;
  final bool isActive;
  final String createdAt;

  factory Contact.fromMap(Map<String, Object?> map) {
    return Contact(
      id: map['id'] as String,
      businessId: map['business_id'] as String,
      nama: map['nama'] as String,
      noWa: (map['no_wa'] as String?) ?? '',
      tipe: ContactType.fromCode((map['tipe'] as String?) ?? 'PELANGGAN'),
      catatan: (map['catatan'] as String?) ?? '',
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'business_id': businessId,
      'nama': nama,
      'no_wa': noWa,
      'tipe': tipe.code,
      'catatan': catatan,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }
}

class ContactWithBalance {
  const ContactWithBalance({
    required this.contact,
    this.sisaPiutang = 0,
    this.sisaUtang = 0,
  });

  final Contact contact;
  final int sisaPiutang;
  final int sisaUtang;

  String get id => contact.id;
  String get nama => contact.nama;
  String get noWa => contact.noWa;
  int get totalSisaKasbon => sisaPiutang + sisaUtang;
}
