import 'package:flutter/material.dart';
import 'package:servispilot_mobile/features/work_orders/models/catalog_models.dart';
import 'package:servispilot_mobile/features/work_orders/models/user_admin.dart';
import 'package:servispilot_mobile/features/work_orders/presentation/work_orders_controller.dart';

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({required this.controller, super.key});

  final WorkOrdersController controller;

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  String? _selectedCustomerId;
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.controller.loadCustomers();
      await widget.controller.loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yonetim')),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              if (widget.controller.errorMessage != null) ...[
                _Banner(message: widget.controller.errorMessage!),
                const SizedBox(height: 12),
              ],
              _CustomersPanel(
                customers: widget.controller.customers,
                isBusy: widget.controller.isCatalogLoading,
                onAdd: () => _editCustomer(null),
                onEdit: _editCustomer,
                onSelect: (customer) async {
                  setState(() {
                    _selectedCustomerId = customer.id;
                    _selectedLocationId = null;
                  });
                  await widget.controller.loadLocations(customer.id);
                },
              ),
              const SizedBox(height: 16),
              _LocationsPanel(
                customers: widget.controller.customers,
                locations: widget.controller.locations,
                selectedCustomerId: _selectedCustomerId,
                isBusy: widget.controller.isCatalogLoading,
                onCustomerChanged: (value) async {
                  setState(() {
                    _selectedCustomerId = value;
                    _selectedLocationId = null;
                  });
                  if (value != null) {
                    await widget.controller.loadLocations(value);
                  }
                },
                onAdd: _selectedCustomerId == null
                    ? null
                    : () => _editLocation(null, _selectedCustomerId!),
                onEdit: (location) =>
                    _editLocation(location, location.customerId),
                onSelect: (location) async {
                  setState(() {
                    _selectedLocationId = location.id;
                  });
                  await widget.controller.loadAssets(location.id);
                },
              ),
              const SizedBox(height: 16),
              _AssetsPanel(
                locations: widget.controller.locations,
                assets: widget.controller.assets,
                selectedLocationId: _selectedLocationId,
                isBusy: widget.controller.isCatalogLoading,
                onLocationChanged: (value) async {
                  setState(() {
                    _selectedLocationId = value;
                  });
                  if (value != null) {
                    await widget.controller.loadAssets(value);
                  }
                },
                onAdd: _selectedLocationId == null
                    ? null
                    : () => _editAsset(null, _selectedLocationId!),
                onEdit: (asset) => _editAsset(asset, asset.locationId),
              ),
              const SizedBox(height: 16),
              _UsersPanel(
                users: widget.controller.users,
                isBusy: widget.controller.isCatalogLoading,
                onAdd: () => _editUser(null),
                onEdit: _editUser,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editCustomer(CustomerLookup? customer) async {
    final result = await showDialog<_CustomerFormResult>(
      context: context,
      builder: (_) => _CustomerDialog(customer: customer),
    );
    if (result == null) {
      return;
    }

    await widget.controller.saveCustomer(
      id: customer?.id,
      companyName: result.companyName,
      contactName: result.contactName,
      phone: result.phone,
      email: result.email,
      address: result.address,
    );
  }

  Future<void> _editLocation(
      LocationLookup? location, String customerId) async {
    final result = await showDialog<_LocationFormResult>(
      context: context,
      builder: (_) => _LocationDialog(location: location),
    );
    if (result == null) {
      return;
    }

    await widget.controller.saveLocation(
      id: location?.id,
      customerId: customerId,
      name: result.name,
      addressLine: result.addressLine,
      city: result.city,
      notes: result.notes,
    );
  }

  Future<void> _editAsset(AssetLookup? asset, String locationId) async {
    final result = await showDialog<_AssetFormResult>(
      context: context,
      builder: (_) => _AssetDialog(asset: asset),
    );
    if (result == null) {
      return;
    }

    await widget.controller.saveAsset(
      id: asset?.id,
      locationId: locationId,
      assetType: result.assetType,
      brand: result.brand,
      model: result.model,
      serialNumber: result.serialNumber,
      assetTag: result.assetTag,
      notes: result.notes,
    );
  }

  Future<void> _editUser(UserAdmin? user) async {
    final result = await showDialog<_UserFormResult>(
      context: context,
      builder: (_) => _UserDialog(user: user),
    );
    if (result == null) {
      return;
    }

    await widget.controller.saveUser(
      id: user?.id,
      fullName: result.fullName,
      email: result.email,
      role: result.role,
      isActive: result.isActive,
      password: result.password,
    );
  }
}

class _CustomersPanel extends StatelessWidget {
  const _CustomersPanel({
    required this.customers,
    required this.isBusy,
    required this.onAdd,
    required this.onEdit,
    required this.onSelect,
  });

  final List<CustomerLookup> customers;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<CustomerLookup> onEdit;
  final ValueChanged<CustomerLookup> onSelect;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Musteriler',
      actionLabel: 'Musteri ekle',
      onAction: isBusy ? null : onAdd,
      children: customers
          .map(
            (customer) => ListTile(
              title: Text(customer.companyName),
              subtitle: Text(customer.phone ?? ''),
              onTap: () => onSelect(customer),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: isBusy ? null : () => onEdit(customer),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _LocationsPanel extends StatelessWidget {
  const _LocationsPanel({
    required this.customers,
    required this.locations,
    required this.selectedCustomerId,
    required this.isBusy,
    required this.onCustomerChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onSelect,
  });

  final List<CustomerLookup> customers;
  final List<LocationLookup> locations;
  final String? selectedCustomerId;
  final bool isBusy;
  final ValueChanged<String?> onCustomerChanged;
  final VoidCallback? onAdd;
  final ValueChanged<LocationLookup> onEdit;
  final ValueChanged<LocationLookup> onSelect;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Lokasyonlar',
      actionLabel: 'Lokasyon ekle',
      onAction: isBusy ? null : onAdd,
      header: DropdownButtonFormField<String>(
        key: ValueKey('customer.$selectedCustomerId'),
        initialValue: selectedCustomerId,
        decoration: const InputDecoration(
          labelText: 'Musteri sec',
          border: OutlineInputBorder(),
        ),
        items: customers
            .map(
              (customer) => DropdownMenuItem<String>(
                value: customer.id,
                child: Text(customer.companyName),
              ),
            )
            .toList(),
        onChanged: isBusy ? null : onCustomerChanged,
      ),
      children: locations
          .map(
            (location) => ListTile(
              title: Text(location.name),
              subtitle: Text('${location.city} - ${location.addressLine}'),
              onTap: () => onSelect(location),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: isBusy ? null : () => onEdit(location),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _AssetsPanel extends StatelessWidget {
  const _AssetsPanel({
    required this.locations,
    required this.assets,
    required this.selectedLocationId,
    required this.isBusy,
    required this.onLocationChanged,
    required this.onAdd,
    required this.onEdit,
  });

  final List<LocationLookup> locations;
  final List<AssetLookup> assets;
  final String? selectedLocationId;
  final bool isBusy;
  final ValueChanged<String?> onLocationChanged;
  final VoidCallback? onAdd;
  final ValueChanged<AssetLookup> onEdit;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Cihazlar',
      actionLabel: 'Cihaz ekle',
      onAction: isBusy ? null : onAdd,
      header: DropdownButtonFormField<String>(
        key: ValueKey('location.$selectedLocationId'),
        initialValue: selectedLocationId,
        decoration: const InputDecoration(
          labelText: 'Lokasyon sec',
          border: OutlineInputBorder(),
        ),
        items: locations
            .map(
              (location) => DropdownMenuItem<String>(
                value: location.id,
                child: Text(location.name),
              ),
            )
            .toList(),
        onChanged: isBusy ? null : onLocationChanged,
      ),
      children: assets
          .map(
            (asset) => ListTile(
              title: Text(asset.displayName),
              subtitle: Text(asset.assetTag ?? asset.assetType),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: isBusy ? null : () => onEdit(asset),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _UsersPanel extends StatelessWidget {
  const _UsersPanel({
    required this.users,
    required this.isBusy,
    required this.onAdd,
    required this.onEdit,
  });

  final List<UserAdmin> users;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<UserAdmin> onEdit;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Kullanicilar',
      actionLabel: 'Kullanici ekle',
      onAction: isBusy ? null : onAdd,
      children: users
          .map(
            (user) => ListTile(
              title: Text(user.fullName),
              subtitle: Text('${user.email} - ${user.role.toUpperCase()}'),
              leading: Icon(
                user.isActive ? Icons.check_circle : Icons.block,
                color: user.isActive ? const Color(0xFF059669) : Colors.black45,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: isBusy ? null : () => onEdit(user),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.children,
    this.header,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onAction;
  final Widget? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ],
            ),
            if (header != null) ...[
              const SizedBox(height: 12),
              header!,
            ],
            const SizedBox(height: 8),
            if (children.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Kayit yok.'),
              )
            else
              ...children,
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFFB91C1C),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CustomerDialog extends StatelessWidget {
  _CustomerDialog({required CustomerLookup? customer})
      : companyName = TextEditingController(text: customer?.companyName),
        contactName = TextEditingController(text: customer?.contactName),
        phone = TextEditingController(text: customer?.phone),
        email = TextEditingController(),
        address = TextEditingController();

  final TextEditingController companyName;
  final TextEditingController contactName;
  final TextEditingController phone;
  final TextEditingController email;
  final TextEditingController address;

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Musteri',
      fields: [
        _field(companyName, 'Sirket adi', isRequired: true),
        _field(contactName, 'Yetkili'),
        _field(phone, 'Telefon'),
        _field(email, 'E-posta'),
        _field(address, 'Adres'),
      ],
      onSubmit: () => _CustomerFormResult(
        companyName.text,
        contactName.text,
        phone.text,
        email.text,
        address.text,
      ),
    );
  }
}

class _LocationDialog extends StatelessWidget {
  _LocationDialog({required LocationLookup? location})
      : name = TextEditingController(text: location?.name),
        addressLine = TextEditingController(text: location?.addressLine),
        city = TextEditingController(text: location?.city),
        notes = TextEditingController();

  final TextEditingController name;
  final TextEditingController addressLine;
  final TextEditingController city;
  final TextEditingController notes;

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Lokasyon',
      fields: [
        _field(name, 'Lokasyon adi', isRequired: true),
        _field(addressLine, 'Adres', isRequired: true),
        _field(city, 'Sehir', isRequired: true),
        _field(notes, 'Not'),
      ],
      onSubmit: () => _LocationFormResult(
        name.text,
        addressLine.text,
        city.text,
        notes.text,
      ),
    );
  }
}

class _AssetDialog extends StatelessWidget {
  _AssetDialog({required AssetLookup? asset})
      : assetType = TextEditingController(text: asset?.assetType),
        brand = TextEditingController(text: asset?.brand),
        model = TextEditingController(text: asset?.model),
        serialNumber = TextEditingController(text: asset?.serialNumber),
        assetTag = TextEditingController(text: asset?.assetTag),
        notes = TextEditingController();

  final TextEditingController assetType;
  final TextEditingController brand;
  final TextEditingController model;
  final TextEditingController serialNumber;
  final TextEditingController assetTag;
  final TextEditingController notes;

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Cihaz',
      fields: [
        _field(assetType, 'Cihaz tipi', isRequired: true),
        _field(brand, 'Marka', isRequired: true),
        _field(model, 'Model', isRequired: true),
        _field(serialNumber, 'Seri no', isRequired: true),
        _field(assetTag, 'Etiket'),
        _field(notes, 'Not'),
      ],
      onSubmit: () => _AssetFormResult(
        assetType.text,
        brand.text,
        model.text,
        serialNumber.text,
        assetTag.text,
        notes.text,
      ),
    );
  }
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.user});

  final UserAdmin? user;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final TextEditingController fullName;
  late final TextEditingController email;
  late final TextEditingController password;
  late String role;
  late bool isActive;

  @override
  void initState() {
    super.initState();
    fullName = TextEditingController(text: widget.user?.fullName);
    email = TextEditingController(text: widget.user?.email);
    password = TextEditingController();
    role = widget.user?.role ?? 'technician';
    isActive = widget.user?.isActive ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return _FormDialog(
      title: 'Kullanici',
      fields: [
        _field(fullName, 'Ad soyad', isRequired: true),
        _field(email, 'E-posta', isRequired: true),
        _field(password, widget.user == null ? 'Sifre' : 'Yeni sifre'),
        DropdownButtonFormField<String>(
          initialValue: role,
          decoration: const InputDecoration(
            labelText: 'Rol',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'admin', child: Text('Admin')),
            DropdownMenuItem(value: 'operations', child: Text('Operations')),
            DropdownMenuItem(value: 'technician', child: Text('Technician')),
          ],
          onChanged: (value) {
            if (value == null) {
              return;
            }
            setState(() => role = value);
          },
        ),
        SwitchListTile(
          value: isActive,
          contentPadding: EdgeInsets.zero,
          title: const Text('Aktif'),
          onChanged: (value) => setState(() => isActive = value),
        ),
      ],
      onSubmit: () => _UserFormResult(
        fullName.text,
        email.text,
        role,
        isActive,
        password.text.trim().isEmpty ? null : password.text,
      ),
    );
  }
}

class _FormDialog<T> extends StatefulWidget {
  const _FormDialog({
    required this.title,
    required this.fields,
    required this.onSubmit,
  });

  final String title;
  final List<Widget> fields;
  final T Function() onSubmit;

  @override
  State<_FormDialog<T>> createState() => _FormDialogState<T>();
}

class _FormDialogState<T> extends State<_FormDialog<T>> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: widget.fields
                  .map(
                    (field) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: field,
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgec'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.of(context).pop<T>(widget.onSubmit());
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

TextFormField _field(
  TextEditingController controller,
  String label, {
  bool isRequired = false,
}) {
  return TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: isRequired
        ? (value) =>
            value == null || value.trim().isEmpty ? '$label gerekli.' : null
        : null,
  );
}

class _CustomerFormResult {
  const _CustomerFormResult(
    this.companyName,
    this.contactName,
    this.phone,
    this.email,
    this.address,
  );

  final String companyName;
  final String contactName;
  final String phone;
  final String email;
  final String address;
}

class _LocationFormResult {
  const _LocationFormResult(this.name, this.addressLine, this.city, this.notes);

  final String name;
  final String addressLine;
  final String city;
  final String notes;
}

class _AssetFormResult {
  const _AssetFormResult(
    this.assetType,
    this.brand,
    this.model,
    this.serialNumber,
    this.assetTag,
    this.notes,
  );

  final String assetType;
  final String brand;
  final String model;
  final String serialNumber;
  final String assetTag;
  final String notes;
}

class _UserFormResult {
  const _UserFormResult(
    this.fullName,
    this.email,
    this.role,
    this.isActive,
    this.password,
  );

  final String fullName;
  final String email;
  final String role;
  final bool isActive;
  final String? password;
}
