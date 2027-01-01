import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'driver_home.dart';
import 'operations.dart';

void main() => runApp(const DriverApp());

class DriverApp extends StatelessWidget {
  const DriverApp({super.key, this.operations});

  final Operations? operations;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MySkoller Driver',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: DriverHome(operations: operations),
  );
}
