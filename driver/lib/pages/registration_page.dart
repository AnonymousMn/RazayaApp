import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import 'pickup_map_page.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({
    super.key,
    this.currentPassengerCount = 0,
    this.vehicleSeats,
    this.driverRating,
    this.demoValues = true,
  });

  final int currentPassengerCount;
  final int? vehicleSeats;
  final double? driverRating;
  final bool demoValues;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final form = GlobalKey<FormState>();
  final values = <String, dynamic>{};
  LatLng? pickupLocation;

  Future<void> choosePickupLocation() async {
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => PickupMapPicker(initialPosition: pickupLocation),
      ),
    );
    if (selected != null && mounted) {
      setState(() => pickupLocation = selected);
    }
  }

  Widget field(String key, String label, {bool phone = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      decoration: InputDecoration(labelText: label),
      keyboardType: phone ? TextInputType.phone : TextInputType.text,
      onSaved: (value) => values[key] = value!.trim(),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return 'Required';
        if (phone && !RegExp(r'^\+?[0-9 ()-]{9,20}$').hasMatch(text)) {
          return 'Enter a valid phone number';
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Register passenger')),
    body: Stack(
      fit: StackFit.expand,
      children: [
        const AppGlassBackground(),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Passenger details',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  field('name', 'Passenger full name'),
                  field('pickup', 'Pickup address or collection point'),
                  OutlinedButton.icon(
                    onPressed: choosePickupLocation,
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(
                      pickupLocation == null
                          ? 'Choose pickup point on map'
                          : 'Change pickup point on map',
                    ),
                  ),
                  if (pickupLocation != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 12),
                      child: Text(
                        'Map point · ${pickupLocation!.latitude.toStringAsFixed(5)}, '
                        '${pickupLocation!.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                  field('destination', 'Destination'),
                  field('guardian', 'Parent or guardian name'),
                  field('phone', 'Parent or guardian phone', phone: true),
                  GlassSurface(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Passenger request preview',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${widget.currentPassengerCount} passengers currently onboard · '
                          '${widget.vehicleSeats == null ? 'Seat count not configured' : '${widget.vehicleSeats} seats'} · '
                          '${widget.driverRating == null ? 'Rating not configured' : '${widget.driverRating} / 5 driver rating'}'
                          '${widget.demoValues ? ' · demo values' : ''}',
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'The request will stay pending. Passenger-app notifications are not connected yet.',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate()) {
                        form.currentState!.save();
                        Navigator.pop(context, {
                          ...values,
                          if (pickupLocation != null) ...{
                            'pickup_latitude': pickupLocation!.latitude,
                            'pickup_longitude': pickupLocation!.longitude,
                          },
                          'request_context': {
                            'current_passenger_count':
                                widget.currentPassengerCount,
                            'vehicle_seats': widget.vehicleSeats,
                            'driver_rating': widget.driverRating,
                            'demo_values': widget.demoValues,
                          },
                        });
                      }
                    },
                    child: const Text('Submit registration'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
