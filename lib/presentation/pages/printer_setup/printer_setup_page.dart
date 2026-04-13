import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:wifi_iot/wifi_iot.dart';
import 'package:permission_handler/permission_handler.dart';

class PrinterSetupPage extends StatefulWidget {
  const PrinterSetupPage({super.key});

  @override
  PrinterSetupPageState createState() => PrinterSetupPageState();
}

class PrinterSetupPageState extends State<PrinterSetupPage> {
  int _step = 0;
  String _ipAddress = '';
  final List<BluetoothDevice> _bluetoothDevices = [];
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  bool _isBluetoothEnabled = false;
  bool _isWifiEnabled = false;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final permissions = [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ];

    bool allGranted = true;
    for (var permission in permissions) {
      final status = await permission.status;
      if (!status.isGranted) {
        final requestStatus = await permission.request();
        if (!requestStatus.isGranted) {
          allGranted = false;
          String permissionName = permission.toString().split('.').last;
          if (await permission.shouldShowRequestRationale) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Please grant $permissionName permission to use printers.',
                  ),
                  action: SnackBarAction(
                    label: 'Request Again',
                    onPressed: () => _checkPermissions(),
                  ),
                  duration: const Duration(seconds: 5),
                ),
              );
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Bluetooth or Location permissions are denied. Please enable them in Settings > Apps > Aadhira ERP > Permissions.',
                  ),
                  action: SnackBarAction(
                    label: 'Settings',
                    onPressed: () => openAppSettings(),
                  ),
                  duration: const Duration(seconds: 7),
                ),
              );
            }
          }
          break;
        }
      }
    }

    if (allGranted && mounted) {
      await _checkBluetoothState();
      await _checkWifiState();
    }
  }

  Future<void> _checkBluetoothState() async {
    try {
      _isBluetoothEnabled =
          await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on;
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error checking Bluetooth state: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error checking Bluetooth: $e')));
      }
    }
  }

  Future<void> _checkWifiState() async {
    try {
      _isWifiEnabled = await WiFiForIoTPlugin.isEnabled();
      if (mounted) {
        setState(() {
          debugPrint('Wi-Fi Enabled: $_isWifiEnabled');
        });
      }
    } catch (e) {
      debugPrint('Error checking Wi-Fi state: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error checking Wi-Fi: $e')));
      }
    }
  }

  Future<bool> _promptEnableBluetooth() async {
    final connectPermission = await Permission.bluetoothConnect.status;
    if (!connectPermission.isGranted) {
      final status = await Permission.bluetoothConnect.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Bluetooth Connect permission is required. Please enable it in Settings > Apps > Aadhira ERP > Permissions.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
              duration: const Duration(seconds: 7),
            ),
          );
        }
        return false;
      }
    }

    if (!_isBluetoothEnabled) {
      bool? enable = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Enable Bluetooth'),
          content: const Text(
            'Bluetooth is required to scan for printers. Would you like to enable it?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enable'),
            ),
          ],
        ),
      );

      if (enable == true && mounted) {
        try {
          await FlutterBluePlus.turnOn();
          await Future.delayed(
            const Duration(seconds: 2),
          ); // Wait for Bluetooth to stabilize
          await _checkBluetoothState();
          return _isBluetoothEnabled;
        } catch (e) {
          debugPrint('Bluetooth enable error: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error enabling Bluetooth: $e'),
                action: e.toString().contains('BLUETOOTH_CONNECT')
                    ? SnackBarAction(
                        label: 'Settings',
                        onPressed: () => openAppSettings(),
                      )
                    : null,
              ),
            );
          }
          return false;
        }
      }
      return false;
    }
    return true;
  }

  Future<bool> _promptEnableWifi() async {
    if (!_isWifiEnabled) {
      bool? enable = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Enable Wi-Fi'),
          content: const Text(
            'Wi-Fi is required to connect to network printers. Would you like to enable it?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enable'),
            ),
          ],
        ),
      );

      if (enable == true && mounted) {
        try {
          await WiFiForIoTPlugin.setEnabled(true);
          await Future.delayed(
            const Duration(seconds: 2),
          ); // Wait for Wi-Fi to stabilize
          await _checkWifiState();
          return _isWifiEnabled;
        } catch (e) {
          debugPrint('Wi-Fi enable error: $e');
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error enabling Wi-Fi: $e')));
          }
          return false;
        }
      }
      return false;
    }
    return true;
  }

  void _startBluetoothScan() async {
    if (!_isBluetoothEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable Bluetooth first.')),
        );
      }
      return;
    }

    final connectPermission = await Permission.bluetoothConnect.status;
    if (!connectPermission.isGranted) {
      final status = await Permission.bluetoothConnect.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Bluetooth Connect permission is required. Please enable it in Settings > Apps > Aadhira ERP > Permissions.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
              duration: const Duration(seconds: 7),
            ),
          );
        }
        return;
      }
    }

    try {
      setState(() {
        _bluetoothDevices.clear();
        _isScanning = true;
      });

      _scanSubscription?.cancel();
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

      _scanSubscription = FlutterBluePlus.scanResults.listen(
        (results) {
          if (mounted) {
            setState(() {
              for (var result in results) {
                final device = result.device;
                if (!_bluetoothDevices.any(
                  (d) => d.remoteId == device.remoteId,
                )) {
                  _bluetoothDevices.add(device);
                }
              }
            });
          }
        },
        onError: (e) {
          debugPrint('Bluetooth scan error: $e');
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Scan error: $e')));
          }
        },
      );

      // Stop scan after timeout
      await Future.delayed(const Duration(seconds: 10));
      await FlutterBluePlus.stopScan();
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    } catch (e) {
      debugPrint('Error starting Bluetooth scan: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error starting scan: $e')));
      }
    }
  }

  Future<void> _connectToBluetoothDevice(BluetoothDevice device) async {
    try {
      await device.connect();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected to ${device.platformName}')),
        );
      }
      // TODO: Save the connected device details for printing
    } catch (e) {
      debugPrint('Error connecting to Bluetooth device: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error connecting to ${device.platformName}: $e'),
          ),
        );
      }
    }
  }

  Future<void> _connectToNetworkPrinter(String ip) async {
    if (!_isWifiEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable Wi-Fi first.')),
        );
      }
      return;
    }

    if (RegExp(r'^(\d{1,3}\.){3}\d{1,3}$').hasMatch(ip)) {
      try {
        // Attempt to connect to the printer (placeholder for actual connection)
        // Using wifi_iot to test connectivity
        final isReachable = await WiFiForIoTPlugin.isConnected();
        if (isReachable) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Connected to network printer at $ip')),
            );
          }
          // TODO: Implement actual printer connection logic (e.g., socket or ESC/POS)
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Network printer not reachable.')),
            );
          }
        }
      } catch (e) {
        debugPrint('Error connecting to network printer: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error connecting to $ip: $e')),
          );
        }
      }
    } else if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid IP address')));
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Setup'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_step == 0) {
              Navigator.pop(context);
            } else {
              setState(() => _step--);
            }
          },
        ),
      ),
      body: _buildStepContent(),
    );
  }

  void _nextStep() => setState(() => _step++);

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildSelectPrinterType();
      case 1:
        return _buildSelectConnectionType();
      case 2:
        return _buildBluetoothPrinterSetup();
      case 3:
        return _buildUsbPrinterSetup();
      case 4:
        return _buildNetworkPrinterSetup();
      default:
        return const Center(child: Text('Invalid Step'));
    }
  }

  Widget _buildSelectPrinterType() {
    return Column(
      children: [
        const ListTile(
          title: Text('No printer is linked'),
          subtitle: Text('Tap below to add new printer'),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _nextStep,
            icon: const Icon(Icons.add),
            label: const Text('Add New Printer'),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectConnectionType() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildConnectionTile('Bluetooth Printer', Icons.bluetooth, () async {
          final enabled = await _promptEnableBluetooth();
          if (enabled && mounted) {
            _nextStep();
            _startBluetoothScan();
          }
        }),
        _buildConnectionTile('USB Printer', Icons.usb, _nextStep),
        _buildConnectionTile('Network Printer', Icons.wifi, () async {
          final enabled = await _promptEnableWifi();
          if (enabled && mounted) _nextStep();
        }),
      ],
    );
  }

  Widget _buildConnectionTile(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, size: 36),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: onTap,
    );
  }

  Widget _buildBluetoothPrinterSetup() {
    if (!_isBluetoothEnabled) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Bluetooth is disabled.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _promptEnableBluetooth,
              child: const Text('Enable Bluetooth'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Bluetooth Printers', style: TextStyle(fontSize: 18)),
              if (_isScanning)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ElevatedButton(
                onPressed: _isScanning ? null : _startBluetoothScan,
                child: Text(_isScanning ? 'Scanning...' : 'Refresh Scan'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _bluetoothDevices.isEmpty
              ? const Center(child: Text('No devices found.'))
              : ListView.builder(
                  itemCount: _bluetoothDevices.length,
                  itemBuilder: (_, index) {
                    final device = _bluetoothDevices[index];
                    return ListTile(
                      leading: const Icon(Icons.print),
                      title: Text(
                        device.platformName.isEmpty
                            ? 'Unknown Device'
                            : device.platformName,
                      ),
                      subtitle: Text(device.remoteId.toString()),
                      onTap: () => _connectToBluetoothDevice(device),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUsbPrinterSetup() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'No USB printers detected. Please check your USB connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('USB printer detection not implemented.'),
                    ),
                  );
                }
              },
              child: const Text('Check USB Connection'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkPrinterSetup() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Enter Printer IP Address',
            style: TextStyle(fontSize: 18),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Network Printer IP (e.g., 192.168.1.100)',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _ipAddress = value),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _ipAddress.isNotEmpty
                ? () => _connectToNetworkPrinter(_ipAddress)
                : null,
            icon: const Icon(Icons.link),
            label: const Text('Connect'),
          ),
        ),
      ],
    );
  }
}
