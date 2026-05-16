class CustomerLookup {
  const CustomerLookup({
    required this.id,
    required this.companyName,
    required this.contactName,
    required this.phone,
  });

  final String id;
  final String companyName;
  final String? contactName;
  final String? phone;

  factory CustomerLookup.fromJson(Map<String, dynamic> json) {
    return CustomerLookup(
      id: json['id'] as String,
      companyName: json['companyName'] as String? ?? '',
      contactName: json['contactName'] as String?,
      phone: json['phone'] as String?,
    );
  }
}

class LocationLookup {
  const LocationLookup({
    required this.id,
    required this.customerId,
    required this.name,
    required this.addressLine,
    required this.city,
  });

  final String id;
  final String customerId;
  final String name;
  final String addressLine;
  final String city;

  factory LocationLookup.fromJson(Map<String, dynamic> json) {
    return LocationLookup(
      id: json['id'] as String,
      customerId: json['customerId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      addressLine: json['addressLine'] as String? ?? '',
      city: json['city'] as String? ?? '',
    );
  }
}

class AssetLookup {
  const AssetLookup({
    required this.id,
    required this.locationId,
    required this.assetType,
    required this.brand,
    required this.model,
    required this.serialNumber,
    required this.assetTag,
  });

  final String id;
  final String locationId;
  final String assetType;
  final String brand;
  final String model;
  final String serialNumber;
  final String? assetTag;

  String get displayName => '$brand $model - $serialNumber';

  factory AssetLookup.fromJson(Map<String, dynamic> json) {
    return AssetLookup(
      id: json['id'] as String,
      locationId: json['locationId'] as String? ?? '',
      assetType: json['assetType'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      serialNumber: json['serialNumber'] as String? ?? '',
      assetTag: json['assetTag'] as String?,
    );
  }
}
