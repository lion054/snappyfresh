// Delivery address and zone models

class DeliveryAddress {
  final String? id;
  final String? firstName;
  final String? lastName;
  final String streetAddress;
  final String city;
  final String? state;
  final String postalCode;
  final String? phoneNumber;
  final double? latitude;
  final double? longitude;
  final String? instructions;
  final String? label;
  final bool isDefault;

  DeliveryAddress({
    this.id,
    this.firstName,
    this.lastName,
    required this.streetAddress,
    required this.city,
    this.state,
    required this.postalCode,
    this.phoneNumber,
    this.latitude,
    this.longitude,
    this.instructions,
    this.label,
    this.isDefault = false,
  });

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) {
    return DeliveryAddress(
      id: json['id']?.toString(),
      firstName: json['firstName'],
      lastName: json['lastName'],
      streetAddress: json['streetAddress'] ?? json['street'] ?? '',
      city: json['city'] ?? '',
      state: json['state'],
      postalCode: json['postalCode'] ?? json['zipCode'] ?? '',
      phoneNumber: json['phoneNumber'] ?? json['phone'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      instructions: json['instructions'] ?? json['notes'],
      label: json['label'] ?? json['addressName'],
      isDefault: json['isDefault'] ?? json['default'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'streetAddress': streetAddress,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'phoneNumber': phoneNumber,
    'latitude': latitude,
    'longitude': longitude,
    'instructions': instructions,
    'label': label,
    'isDefault': isDefault,
  };

  String get fullName => [firstName, lastName]
      .where((s) => s != null && s.isNotEmpty)
      .join(' ');

  String get fullAddress => [streetAddress, city, state, postalCode]
      .where((s) => s != null && s.isNotEmpty)
      .join(', ');

  // Aliases for backward compatibility
  String get street => streetAddress;
  String? get phone => phoneNumber;

  DeliveryAddress copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? streetAddress,
    String? city,
    String? state,
    String? postalCode,
    String? phoneNumber,
    double? latitude,
    double? longitude,
    String? instructions,
    String? label,
    bool? isDefault,
  }) {
    return DeliveryAddress(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      streetAddress: streetAddress ?? this.streetAddress,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      instructions: instructions ?? this.instructions,
      label: label ?? this.label,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

class DeliveryZone {
  final String id;
  final String name;
  final double deliveryCharge;
  final double? minOrderAmount;
  final List<ZoneLocation>? locations;

  DeliveryZone({
    required this.id,
    required this.name,
    required this.deliveryCharge,
    this.minOrderAmount,
    this.locations,
  });

  factory DeliveryZone.fromJson(Map<String, dynamic> json) {
    return DeliveryZone(
      id: json['code']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      deliveryCharge: (json['deliveryCharge'] as num?)?.toDouble() ?? 0.0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble(),
      locations: (json['locations'] as List<dynamic>?)
          ?.map((l) => ZoneLocation.fromJson(l as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ZoneLocation {
  final double latitude;
  final double longitude;
  final String? name;

  ZoneLocation({
    required this.latitude,
    required this.longitude,
    this.name,
  });

  factory ZoneLocation.fromJson(Map<String, dynamic> json) {
    return ZoneLocation(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      name: json['name'],
    );
  }
}

class DeliveryCharge {
  final String id;
  final String name;
  final double charge;
  final String? description;

  DeliveryCharge({
    required this.id,
    required this.name,
    required this.charge,
    this.description,
  });

  factory DeliveryCharge.fromJson(Map<String, dynamic> json) {
    return DeliveryCharge(
      id: json['code']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      charge: (json['charge'] as num?)?.toDouble() ??
              (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description'],
    );
  }
}

// Models matching Angular interfaces for delivery zones
// From Angular: interfaces.ts

/// Location with latitude and longitude
class GeoLocation {
  final double latitude;
  final double longitude;

  GeoLocation({
    required this.latitude,
    required this.longitude,
  });

  factory GeoLocation.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return GeoLocation(latitude: 0, longitude: 0);
    }
    return GeoLocation(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Suburb within a city
class Suburb {
  final String name;
  final GeoLocation? location;

  Suburb({
    required this.name,
    this.location,
  });

  factory Suburb.fromJson(Map<String, dynamic> json) {
    return Suburb(
      name: json['name'] ?? '',
      location: json['location'] != null
          ? GeoLocation.fromJson(json['location'] as Map<String, dynamic>)
          : null,
    );
  }
}

/// City within a country
class City {
  final String name;
  final GeoLocation? location;
  final List<Suburb> suburbs;

  City({
    required this.name,
    this.location,
    required this.suburbs,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      name: json['name'] ?? '',
      location: json['location'] != null
          ? GeoLocation.fromJson(json['location'] as Map<String, dynamic>)
          : null,
      suburbs: (json['suburbs'] as List<dynamic>?)
          ?.map((s) => Suburb.fromJson(s as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
}

/// Country with cities and suburbs
class Country {
  final String countryCode;
  final String countryName;
  final GeoLocation? location;
  final List<City> cities;

  Country({
    required this.countryCode,
    required this.countryName,
    this.location,
    required this.cities,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      countryCode: json['countryCode'] ?? '',
      countryName: json['countryName'] ?? '',
      location: json['location'] != null
          ? GeoLocation.fromJson(json['location'] as Map<String, dynamic>)
          : null,
      cities: (json['cities'] as List<dynamic>?)
          ?.map((c) => City.fromJson(c as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
}

/// Business partner details from API
class BusinessPartnerDetails {
  final String cardCode;
  final String cardName;
  final String? emailAddress;
  final String? phone1;
  final String? phone2;
  final String? city;
  final String? country;
  final List<BpAddress> bpAddresses;

  BusinessPartnerDetails({
    required this.cardCode,
    required this.cardName,
    this.emailAddress,
    this.phone1,
    this.phone2,
    this.city,
    this.country,
    required this.bpAddresses,
  });

  factory BusinessPartnerDetails.fromJson(Map<String, dynamic> json) {
    return BusinessPartnerDetails(
      cardCode: json['cardCode'] ?? '',
      cardName: json['cardName'] ?? '',
      emailAddress: json['emailAddress'],
      phone1: json['phone1'],
      phone2: json['phone2'],
      city: json['city'],
      country: json['country'],
      bpAddresses: (json['bpAddresses'] as List<dynamic>?)
          ?.map((a) => BpAddress.fromJson(a as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
}

/// Business partner address
class BpAddress {
  final String? addressName;
  final String? street;
  final String? block;
  final String? city;
  final String? county;
  final String? country;
  final String? zipCode;

  BpAddress({
    this.addressName,
    this.street,
    this.block,
    this.city,
    this.county,
    this.country,
    this.zipCode,
  });

  factory BpAddress.fromJson(Map<String, dynamic> json) {
    return BpAddress(
      addressName: json['addressName'],
      street: json['street'],
      block: json['block'],
      city: json['city'],
      county: json['county'],
      country: json['country'],
      zipCode: json['zipCode'],
    );
  }
}
