import 'package:material_ui/material_ui.dart';

import '../models/vehicle_info.dart';

/// Displays vehicle identity, model specifications, registration details,
/// and safety/compliance status with in-memory editing.
class VehicleInfoScreen extends StatefulWidget {
  const VehicleInfoScreen({
    super.key,
    required this.vehicle,
    required this.onSignOut,
    this.onVehicleUpdated,
  });

  final VehicleInfo vehicle;
  final VoidCallback onSignOut;
  final ValueChanged<VehicleInfo>? onVehicleUpdated;

  @override
  State<VehicleInfoScreen> createState() => _VehicleInfoScreenState();
}

class _VehicleInfoScreenState extends State<VehicleInfoScreen> {
  late VehicleInfo _vehicle;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
  }

  @override
  void didUpdateWidget(covariant VehicleInfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vehicle != widget.vehicle) {
      _vehicle = widget.vehicle;
    }
  }

  Future<void> _openEditSheet() async {
    final updated = await showModalBottomSheet<VehicleInfo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _EditVehicleSheet(vehicle: _vehicle),
    );
    if (!mounted || updated == null) return;

    setState(() => _vehicle = updated);
    widget.onVehicleUpdated?.call(updated);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Vehicle information updated.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Vehicle Info',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _openEditSheet,
            tooltip: 'Edit vehicle details',
            icon: const Icon(Icons.edit_outlined),
          ),
          TextButton.icon(
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1.05),
                    radius: 1.0,
                    colors: [
                      colors.primary.withValues(alpha: isDark ? 0.16 : 0.09),
                      colors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero card showcasing vehicle name, model, and plate.
                      _VehicleHeroCard(vehicle: _vehicle),
                      const SizedBox(height: 18),

                      // Compact spec strip.
                      Row(
                        children: [
                          Expanded(
                            child: _SpecTile(
                              icon: Icons.local_gas_station_outlined,
                              label: 'Fuel',
                              value: _vehicle.fuelType,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SpecTile(
                              icon: Icons.settings_outlined,
                              label: 'Gearbox',
                              value: _vehicle.transmission,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SpecTile(
                              icon: Icons.palette_outlined,
                              label: 'Color',
                              value: _vehicle.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Section: Registration Details.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _SectionTitle(
                            icon: Icons.assignment_outlined,
                            title: 'Registration Details',
                          ),
                          TextButton.icon(
                            onPressed: _openEditSheet,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _RegistrationDetailsCard(vehicle: _vehicle),
                      const SizedBox(height: 22),

                      // Section: Compliance & Safety Readiness.
                      const _SectionTitle(
                        icon: Icons.verified_user_outlined,
                        title: 'Compliance & Safety',
                      ),
                      const SizedBox(height: 12),
                      _ComplianceCard(vehicle: _vehicle),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

class _VehicleHeroCard extends StatelessWidget {
  const _VehicleHeroCard({required this.vehicle});

  final VehicleInfo vehicle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF14253B), Color(0xFF0C1829)]
              : const [Color(0xFF0F2537), Color(0xFF173D52)],
        ),
        border: Border.all(
          color: const Color(0xFF2DD4BF).withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: isDark ? 0.16 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF2DD4BF).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF2DD4BF).withValues(alpha: 0.55),
                  ),
                ),
                child: const Icon(
                  Icons.directions_car_filled_rounded,
                  size: 30,
                  color: Color(0xFF99F6E4),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.vehicleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${vehicle.makeAndModel} • ${vehicle.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // License plate badge & ADAS status pill.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              _LicensePlateBadge(plateNumber: vehicle.registrationNumber),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: const Color(0xFF34D399).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sensors_rounded,
                      size: 14,
                      color: Color(0xFF6EE7B7),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      vehicle.laneAssistEquipped
                          ? 'Lane Assist Ready'
                          : 'Standard Mode',
                      style: const TextStyle(
                        color: Color(0xFFA7F3D0),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LicensePlateBadge extends StatelessWidget {
  const _LicensePlateBadge({required this.plateNumber});

  final String plateNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 32,
            decoration: const BoxDecoration(
              color: Color(0xFF0284C7),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(6)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              plateNumber.toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationDetailsCard extends StatelessWidget {
  const _RegistrationDetailsCard({required this.vehicle});

  final VehicleInfo vehicle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final divider = Divider(
      height: 1,
      indent: 52,
      color: colors.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.directions_car_outlined,
            label: 'Vehicle Name',
            value: vehicle.vehicleName,
          ),
          divider,
          _DetailRow(
            icon: Icons.precision_manufacturing_outlined,
            label: 'Make & Model',
            value: '${vehicle.makeAndModel} (${vehicle.year})',
          ),
          divider,
          _DetailRow(
            icon: Icons.pin_outlined,
            label: 'Registration Number',
            value: vehicle.registrationNumber.toUpperCase(),
          ),
          divider,
          _DetailRow(
            icon: Icons.person_outline_rounded,
            label: 'Registered Owner',
            value: vehicle.ownerName,
          ),
          divider,
          _DetailRow(
            icon: Icons.event_outlined,
            label: 'Registration Date',
            value: vehicle.registrationDate,
          ),
          divider,
          _DetailRow(
            icon: Icons.event_available_outlined,
            label: 'Valid Until',
            value: vehicle.validUntil,
          ),
          divider,
          _DetailRow(
            icon: Icons.account_balance_outlined,
            label: 'Issuing Authority',
            value: vehicle.issuingAuthority,
          ),
          divider,
          _DetailRow(
            icon: Icons.qr_code_2_rounded,
            label: 'Chassis / VIN',
            value: vehicle.chassisNumber,
          ),
          divider,
          _DetailRow(
            icon: Icons.engineering_outlined,
            label: 'Engine Number',
            value: vehicle.engineNumber,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: isDark ? 0.14 : 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplianceCard extends StatelessWidget {
  const _ComplianceCard({required this.vehicle});

  final VehicleInfo vehicle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final divider = Divider(
      height: 1,
      indent: 52,
      color: colors.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.55),
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        children: [
          _StatusRow(
            icon: Icons.security_rounded,
            tint: const Color(0xFF10B981),
            title: 'Insurance Policy',
            subtitle: vehicle.insuranceStatus,
            badge: 'ACTIVE',
          ),
          divider,
          _StatusRow(
            icon: Icons.eco_outlined,
            tint: const Color(0xFF0EA5E9),
            title: 'Emission (PUC)',
            subtitle: vehicle.pucStatus,
            badge: 'VALID',
          ),
          divider,
          _StatusRow(
            icon: Icons.compare_arrows_rounded,
            tint: const Color(0xFFF59E0B),
            title: 'Lane-Assist Compatibility',
            subtitle: vehicle.laneAssistEquipped
                ? 'Sensors calibrated for lane discipline alerts'
                : 'Using phone-based lane guidance fallback',
            badge: vehicle.laneAssistEquipped ? 'READY' : 'BASIC',
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.badge,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              badge,
              style: TextStyle(
                color: tint,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditVehicleSheet extends StatefulWidget {
  const _EditVehicleSheet({required this.vehicle});

  final VehicleInfo vehicle;

  @override
  State<_EditVehicleSheet> createState() => _EditVehicleSheetState();
}

class _EditVehicleSheetState extends State<_EditVehicleSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _makeController;
  late final TextEditingController _modelController;
  late final TextEditingController _yearController;
  late final TextEditingController _regController;
  late final TextEditingController _fuelController;
  late final TextEditingController _colorController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.vehicle.vehicleName);
    _makeController = TextEditingController(text: widget.vehicle.make);
    _modelController = TextEditingController(text: widget.vehicle.model);
    _yearController = TextEditingController(text: '${widget.vehicle.year}');
    _regController =
        TextEditingController(text: widget.vehicle.registrationNumber);
    _fuelController = TextEditingController(text: widget.vehicle.fuelType);
    _colorController = TextEditingController(text: widget.vehicle.color);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _makeController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _regController.dispose();
    _fuelController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    BuildContext context,
    String label,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsedYear = int.tryParse(_yearController.text.trim());
    Navigator.of(context).pop(
      widget.vehicle.copyWith(
        vehicleName: _nameController.text.trim(),
        make: _makeController.text.trim(),
        model: _modelController.text.trim(),
        year: parsedYear ?? widget.vehicle.year,
        registrationNumber: _regController.text.trim().toUpperCase(),
        fuelType: _fuelController.text.trim(),
        color: _colorController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 4, 24, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit vehicle details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: _decoration(
                context,
                'Vehicle name',
                Icons.directions_car_outlined,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter vehicle name'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _makeController,
                    decoration: _decoration(
                      context,
                      'Make',
                      Icons.factory_outlined,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration(
                      context,
                      'Year',
                      Icons.calendar_today_outlined,
                    ),
                    validator: (v) {
                      final year = int.tryParse(v?.trim() ?? '');
                      if (year == null || year < 1950 || year > 2030) {
                        return 'Invalid year';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _modelController,
              decoration: _decoration(
                context,
                'Model',
                Icons.precision_manufacturing_outlined,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter model' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _regController,
              textCapitalization: TextCapitalization.characters,
              decoration: _decoration(
                context,
                'Registration number',
                Icons.pin_outlined,
              ),
              validator: (v) => (v == null || v.trim().length < 4)
                  ? 'Enter registration number'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _fuelController,
                    decoration: _decoration(
                      context,
                      'Fuel type',
                      Icons.local_gas_station_outlined,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _colorController,
                    decoration: _decoration(
                      context,
                      'Color',
                      Icons.palette_outlined,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: const Text(
                  'Save Changes',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
