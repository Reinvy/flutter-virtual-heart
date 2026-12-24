// Komponen shared — pembungkus modal bottom sheet.
//
// Memakai `useRootNavigator: true` secara default agar sheet selalu menutupi
// dock navigasi bawah di `MainShellScaffold` serta memakai warna scrim tema.
import 'package:material_ui/material_ui.dart';

/// Menampilkan modal bottom sheet dengan gaya Atelier.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required Widget child,
  bool isScrollControlled = true,
  bool useRootNavigator = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Theme.of(context).colorScheme.scrim,
    builder: (_) => child,
  );
}
