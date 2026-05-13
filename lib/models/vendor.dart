// Vendor / supplier brand model

class Vendor {
  final String id;
  final String name;
  final String? logoAsset;
  final int productCount;
  final bool isVerified;
  final String? description;

  const Vendor({
    required this.id,
    required this.name,
    this.logoAsset,
    this.productCount = 0,
    this.isVerified = true,
    this.description,
  });

  String get initial => name.isNotEmpty ? name[0].toUpperCase() : '?';

  static const List<Vendor> allVendors = [
    Vendor(id: 'spar', name: 'Spar', productCount: 120, isVerified: true, description: 'Quality groceries and fresh produce'),
    Vendor(id: 'ok', name: 'OK Zimbabwe', productCount: 85, isVerified: true, description: 'Your trusted supermarket partner'),
    Vendor(id: 'pick-n-pay', name: "Pick n Pay", productCount: 95, isVerified: true, description: 'Value and variety every day'),
    Vendor(id: 'cairns', name: 'Cairns Foods', productCount: 60, isVerified: true, description: 'Locally produced food brands'),
    Vendor(id: 'dairibord', name: 'Dairibord', productCount: 40, isVerified: true, description: 'Zimbabwe\'s dairy leader'),
    Vendor(id: 'lobels', name: "Lobel's Bread", productCount: 25, isVerified: true, description: 'Fresh bread baked daily'),
    Vendor(id: 'nzeve', name: 'Nzeve', productCount: 35, isVerified: true, description: 'Premium health products'),
    Vendor(id: 'mazoe', name: 'Mazoe', productCount: 20, isVerified: true, description: 'Iconic Zimbabwean beverages'),
  ];
}
