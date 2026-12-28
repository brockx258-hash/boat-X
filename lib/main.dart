import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const AirdropX());

class AirdropX extends StatelessWidget {
  const AirdropX({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AIRDROP X',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090A0B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD7FF3F),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const DeviceScreen(),
    );
  }
}

class DeviceScreen extends StatefulWidget {
  const DeviceScreen({super.key});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  final Map<String, ScanResult> devices = {};
  StreamSubscription<List<ScanResult>>? subscription;
  bool scanning = false;
  String status = 'Ready to scan';

  Future<void> connect(BluetoothDevice device) async {
  if (scanning) {
    await FlutterBluePlus.stopScan();
    if (mounted) setState(() => scanning = false);
    return;
  }

  try {
    final permissions = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    if (!permissions.values.every((p) => p.isGranted)) {
      if (mounted) {
        setState(() => status = 'Allow Nearby devices permission in Settings.');
      }
      return;
    }

    if (!await FlutterBluePlus.isSupported) {
      if (mounted) {
        setState(() => status = 'Bluetooth LE is not supported on this phone.');
      }
      return;
    }

    final adapter = await FlutterBluePlus.adapterState.first;
    if (adapter != BluetoothAdapterState.on) {
      if (mounted) {
        setState(() => status = 'Please turn Bluetooth ON, then scan again.');
      }
      return;
    }

    await subscription?.cancel();

    if (mounted) {
      setState(() {
        devices.clear();
        scanning = true;
        status = 'Searching for nearby Bluetooth devices...';
      });
    }

    subscription = FlutterBluePlus.scanResults.listen((results) {
      if (!mounted) return;
      setState(() {
        for (final result in results) {
          devices[result.device.remoteId.str] = result;
        }
      });
    });

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 20),
      androidScanMode: AndroidScanMode.lowLatency,
    );

    await FlutterBluePlus.isScanning.where((value) => !value).first;

    if (mounted) {
      setState(() {
        scanning = false;
        status = devices.isEmpty
            ? 'No BLE advertisements detected. Try scanning with earbuds out of the case.'
            : '${devices.length} device(s) found';
      });
    }
  } catch (e) {
    if (mounted) {
      setState(() {
        scanning = false;
        status = 'Bluetooth scan error: $e';
      });
    }
  }
  }
  Future<void>  connect() async {
    if (scanning) {
      await FlutterBluePlus.stopScan();
      setState(() => scanning = false);
      return;
    }

    final permissions = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    if (!permissions.values.every((p) => p.isGranted)) {
      setState(() => status = 'Bluetooth permission is required');
      return;
    }

    if (!await FlutterBluePlus.isSupported) {
      setState(() => status = 'Bluetooth LE is not supported');
      return;
    }

    setState(() {
      devices.clear();
      scanning = true;
      status = 'Searching nearby devices...';
    });

    await subscription?.cancel();

    subscription = FlutterBluePlus.onScanResults.listen((results) {
      if (!mounted) return;
      setState(() {
        for (final result in results) {
          devices[result.device.remoteId.str] = result;
        }
      });
    });

    try {
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 12),
      );
      await Future.delayed(const Duration(seconds: 12));
    } catch (e) {
      status = 'Scan error: $e';
    }

    if (mounted) {
      setState(() {
        scanning = false;
        status = devices.isEmpty
            ? 'No BLE devices found. Try again with earbuds in pairing mode.'
            : '${devices.length} device(s) found';
      });
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    setState(() => status = 'Connecting...');
    try {
      await device.connect(
  license: License.free,
  timeout: const Duration(seconds: 12),
  autoConnect: false,
);
      final services = await device.discoverServices();
      if (mounted) {
        setState(() => status =
            'Connected! ${services.length} Bluetooth services found.');
      }
    } catch (e) {
      if (mounted) setState(() => status = 'Connection failed: $e');
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final found = devices.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AIRDROP X',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'YOUR SOUND.\nYOUR CONTROL.',
            style: TextStyle(
              fontSize: 32,
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF191B1D),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.headphones_rounded,
                  size: 42,
                  color: Color(0xFFD7FF3F),
                ),
                const SizedBox(height: 12),
                const Text(
                  'BLUETOOTH DISCOVERY',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(status, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: scan,
                    icon: Icon(scanning
                        ? Icons.stop
                        : Icons.bluetooth_searching),
                    label: Text(scanning ? 'STOP SCAN' : 'SCAN DEVICES'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD7FF3F),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Text(
            'NEARBY DEVICES  •  ${found.length}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          if (found.isEmpty)
            const Text(
              'No devices listed yet. Tap Scan Devices to begin.',
              style: TextStyle(color: Colors.white54),
            ),
          ...found.map((result) {
            final name = result.device.platformName.isEmpty
                ? 'Unknown device'
                : result.device.platformName;

            return Card(
              color: const Color(0xFF191B1D),
              child: ListTile(
                leading: const Icon(
                  Icons.bluetooth,
                  color: Color(0xFFD7FF3F),
                ),
                title: Text(name),
                subtitle: Text(
                  '${result.device.remoteId.str} • ${result.rssi} dBm',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => connect(result.device),
              ),
            );
          }),
          const SizedBox(height: 20),
          const Text(
            'EARLY ACCESS',
            style: TextStyle(
              color: Color(0xFFD7FF3F),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This version tests Bluetooth Low Energy discovery. '
            'Some earbuds use Bluetooth Classic or private protocols, '
            'so battery and touch controls need further investigation.',
            style: TextStyle(color: Colors.white54, height: 1.5),
          ),
        ],
      ),
    );
  }
}
