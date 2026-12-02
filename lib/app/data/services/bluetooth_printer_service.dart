import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_classic/flutter_blue_classic.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:skylark/app/data/services/storage_service.dart';

/// Extension on BluetoothDevice to provide backwards compatibility with any
/// code expecting `macAdress` (from previous library).
extension BluetoothDeviceExt on BluetoothDevice {
  String get macAdress => address;
}

class BluetoothPrinterService extends GetxService {
  final StorageService _storageService = Get.find<StorageService>();

  /// flutter_blue_classic plugin instance
  final FlutterBlueClassic flutterBlueClassicPlugin = FlutterBlueClassic(usesFineLocation: true);

  BluetoothAdapterState adapterState = BluetoothAdapterState.unknown;
  StreamSubscription<BluetoothAdapterState>? adapterStateSubscription;
  StreamSubscription? scanSubscription;
  StreamSubscription? scanningStateSubscription;
  BluetoothConnection? bluetoothConnection;

  bool userManuallyDisconnected = false;

  final Rx<BluetoothDevice?> connectedDevice = Rx<BluetoothDevice?>(null);
  final Rx<String> connectedDeviceId = Rx<String>('');
  final RxBool isScanning = false.obs;
  final RxBool isConnecting = false.obs;
  final RxString connectingMac = ''.obs;
  final RxBool isConnected = false.obs;
  final RxBool isDeviceConnected = false.obs;
  final Rx<BluetoothDevice?> connectingDevice = Rx<BluetoothDevice?>(null);
  final RxSet<BluetoothDevice> scanResults = <BluetoothDevice>{}.obs;

  final Rxn<BluetoothDevice> selectedPrinter = Rxn<BluetoothDevice>();
  final RxList<BluetoothDevice> onlinePrinters = <BluetoothDevice>[].obs;
  final RxString statusMessage = 'Disconnected'.obs;

  Timer? _statusTimer;

  @override
  void onInit() {
    super.onInit();
    initBluetoothListener();
    autoConnect();

    // Periodic check for connection stability
    _statusTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      checkConnectionStatus();
    });
  }

  @override
  void onClose() {
    adapterStateSubscription?.cancel();
    scanSubscription?.cancel();
    scanningStateSubscription?.cancel();
    _statusTimer?.cancel();
    try {
      bluetoothConnection?.dispose();
    } catch (_) {}
    super.onClose();
  }

  /// Listen for mobile Bluetooth adapter state changes (ON/OFF)
  Future<void> initBluetoothListener() async {
    try {
      adapterState = await flutterBlueClassicPlugin.adapterStateNow;
      adapterStateSubscription?.cancel();
      adapterStateSubscription = flutterBlueClassicPlugin.adapterState.listen((current) {
        adapterState = current;
        if (current == BluetoothAdapterState.on) {
          // If Bluetooth was turned on, auto connect if not connected
          if (connectedDeviceId.value.isEmpty && !isConnecting.value && !userManuallyDisconnected) {
            autoConnect();
          }
        } else if (current == BluetoothAdapterState.off || current == BluetoothAdapterState.turningOff) {
          // Bluetooth turned off on mobile
          handleDisconnectedState();
        }
      });

      scanningStateSubscription?.cancel();
      scanningStateSubscription = flutterBlueClassicPlugin.isScanning.listen((scanning) {
        isScanning.value = scanning;
      });
    } catch (e) {
      if (kDebugMode) print("initBluetoothListener error: $e");
    }
  }

  /// Reset internal state when connection is dropped or turned off
  void handleDisconnectedState() {
    try {
      bluetoothConnection?.dispose();
    } catch (_) {}
    bluetoothConnection = null;
    connectedDevice.value = null;
    selectedPrinter.value = null;
    connectedDeviceId.value = "";
    isDeviceConnected.value = false;
    isConnected.value = false;
    statusMessage.value = 'Disconnected';
  }

  /// Connect to a specific Bluetooth device
  Future<bool> connect(BluetoothDevice device) async {
    userManuallyDisconnected = false;
    isConnecting.value = true;
    connectingDevice.value = device;
    connectingMac.value = device.address;
    statusMessage.value = 'Connecting to ${device.name ?? "device"}...';

    try {
      // Always stop active scanning before connecting to avoid socket collision
      try {
        flutterBlueClassicPlugin.stopScan();
      } catch (_) {}
      isScanning.value = false;

      // Dispose prior connection if active
      if (bluetoothConnection != null) {
        try {
          bluetoothConnection?.dispose();
        } catch (_) {}
        bluetoothConnection = null;
        await Future.delayed(const Duration(milliseconds: 300));
      }

      BluetoothConnection? conn;
      try {
        conn = await flutterBlueClassicPlugin
            .connect(device.address)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Socket retry once after brief pause (printer waking up or socket released)
        await Future.delayed(const Duration(milliseconds: 600));
        conn = await flutterBlueClassicPlugin
            .connect(device.address)
            .timeout(const Duration(seconds: 8));
      }

      if (conn != null && conn.isConnected) {
        bluetoothConnection = conn;
        connectedDevice.value = device;
        selectedPrinter.value = device;
        connectedDeviceId.value = device.address;
        isDeviceConnected.value = true;
        isConnected.value = true;
        userManuallyDisconnected = false;
        statusMessage.value = 'Connected to ${device.name ?? "Printer"}';

        await _storageService.saveLastPrinter(
          mac: device.address,
          name: device.name ?? 'Printer',
        );

        _updateOnlinePrinters();

        conn.input?.listen(
          null,
          onDone: () {
            handleDisconnectedState();
          },
          onError: (e) {
            handleDisconnectedState();
          },
        );
        return true;
      } else {
        isConnected.value = false;
        isDeviceConnected.value = false;
        statusMessage.value = 'Failed to connect to ${device.name ?? "device"}';
      }
    } catch (e) {
      if (kDebugMode) print("Failed to connect to ${device.name}: $e");
      isConnected.value = false;
      isDeviceConnected.value = false;
      statusMessage.value = 'Connection error: $e';
    } finally {
      connectingDevice.value = null;
      connectingMac.value = '';
      isConnecting.value = false;
    }
    return false;
  }

  /// Auto-connect to last connected or bonded printer (from Reliver)
  Future<bool> autoConnect() async {
    if (isConnecting.value) return false;

    // Check if mobile bluetooth is turned on
    bool isOn = false;
    try {
      isOn = await flutterBlueClassicPlugin.isEnabled;
    } catch (e) {
      isOn = false;
    }

    if (!isOn) {
      if (kDebugMode) print("Bluetooth is turned off on mobile. Skipping autoConnect.");
      statusMessage.value = 'Bluetooth is turned off';
      return false;
    }

    if (bluetoothConnection != null &&
        bluetoothConnection?.isConnected == true &&
        connectedDeviceId.value.isNotEmpty) {
      return true;
    }

    isConnecting.value = true;
    statusMessage.value = 'Auto-connecting to printer...';

    try {
      String lastAddress = _storageService.getLastPrinterMac() ?? '';

      // Retrieve bonded (paired) devices first
      List<BluetoothDevice>? bondedList;
      try {
        bondedList = await flutterBlueClassicPlugin.bondedDevices;
      } catch (e) {
        if (kDebugMode) print("Error getting bonded devices: $e");
      }

      if (bondedList != null && bondedList.isNotEmpty) {
        scanResults.addAll(bondedList);
        _updateOnlinePrinters();
      }

      BluetoothDevice? targetDevice;

      // 1. Check if last connected device is among bonded devices
      if (lastAddress.isNotEmpty && bondedList != null) {
        for (var device in bondedList) {
          if (device.address.toLowerCase() == lastAddress.toLowerCase()) {
            targetDevice = device;
            break;
          }
        }
      }

      // 2. If no target found and lastAddress is empty, look for any bonded printer
      if (targetDevice == null && lastAddress.isEmpty && bondedList != null && bondedList.isNotEmpty) {
        for (var device in bondedList) {
          String name = (device.name ?? '').toLowerCase();
          if (name.contains("printer") ||
              name.contains("pos") ||
              name.contains("rpp") ||
              name.contains("mtp") ||
              name.contains("tsc") ||
              name.contains("inner") ||
              name.contains("print") ||
              name.contains("bt") ||
              name.contains("xp")) {
            targetDevice = device;
            break;
          }
        }
        if (targetDevice == null && bondedList.length == 1) {
          targetDevice = bondedList.first;
        }
      }

      // 3. Connect to targetDevice if found in bonded list
      if (targetDevice != null) {
        isConnecting.value = false;
        return await connect(targetDevice);
      }

      // 4. If lastAddress is present but not in bonded list, perform a quick scan
      if (lastAddress.isNotEmpty) {
        Completer<BluetoothDevice?> scanCompleter = Completer<BluetoothDevice?>();
        StreamSubscription? sub;

        sub = flutterBlueClassicPlugin.scanResults.listen((device) {
          scanResults.add(device);
          _updateOnlinePrinters();
          if (device.address.toLowerCase() == lastAddress.toLowerCase()) {
            if (!scanCompleter.isCompleted) {
              scanCompleter.complete(device);
            }
          }
        });

        try {
          flutterBlueClassicPlugin.startScan();
          targetDevice = await scanCompleter.future.timeout(
            const Duration(seconds: 4),
            onTimeout: () => null,
          );
        } catch (_) {
          targetDevice = null;
        } finally {
          try {
            flutterBlueClassicPlugin.stopScan();
          } catch (_) {}
          await sub.cancel();
        }

        if (targetDevice != null) {
          isConnecting.value = false;
          return await connect(targetDevice);
        }
      }
    } catch (e) {
      if (kDebugMode) print("Auto-connect exception: $e");
    } finally {
      isConnecting.value = false;
    }
    return false;
  }

  /// Scan for online and paired Bluetooth devices
  Future<void> scanOnlinePrinters() async {
    final granted = await requestPermissions();
    if (!granted) {
      statusMessage.value = 'Bluetooth permissions required';
      return;
    }

    bool isOn = false;
    try {
      isOn = await flutterBlueClassicPlugin.isEnabled;
    } catch (_) {}

    if (!isOn) {
      statusMessage.value = 'Bluetooth is turned off';
      isScanning.value = false;
      return;
    }

    scanResults.clear();

    // Always include bonded devices first
    try {
      List<BluetoothDevice>? bondedList = await flutterBlueClassicPlugin.bondedDevices;
      if (bondedList != null && bondedList.isNotEmpty) {
        scanResults.addAll(bondedList);
        _updateOnlinePrinters();
      }
    } catch (_) {}

    try {
      isScanning.value = true;
      statusMessage.value = 'Searching for printers...';

      scanSubscription?.cancel();
      scanSubscription = flutterBlueClassicPlugin.scanResults.listen((device) {
        scanResults.add(device);
        _updateOnlinePrinters();
      });

      flutterBlueClassicPlugin.startScan();

      Timer(const Duration(seconds: 10), () async {
        try {
          flutterBlueClassicPlugin.stopScan();
          isScanning.value = false;
          if (onlinePrinters.isNotEmpty) {
            statusMessage.value = 'Found ${onlinePrinters.length} printer(s)';
          } else {
            statusMessage.value = 'No devices found';
          }
        } catch (_) {}
      });
    } catch (e) {
      isScanning.value = false;
    }
  }

  /// Stop ongoing scan
  Future<void> stopScan() async {
    try {
      flutterBlueClassicPlugin.stopScan();
      isScanning.value = false;
    } catch (_) {}
  }

  /// Disconnect current device
  Future<void> disconnect() async {
    userManuallyDisconnected = true;
    handleDisconnectedState();
    await scanOnlinePrinters();
  }

  /// Check connection status
  Future<bool> checkConnectionStatus() async {
    bool isOn = false;
    try {
      isOn = await flutterBlueClassicPlugin.isEnabled;
    } catch (_) {}

    if (!isOn) {
      if (isDeviceConnected.value || bluetoothConnection != null) {
        handleDisconnectedState();
      }
      return false;
    }

    if (bluetoothConnection != null) {
      if (bluetoothConnection?.isConnected == false) {
        handleDisconnectedState();
        return false;
      }
      isConnected.value = true;
      isDeviceConnected.value = true;
      return true;
    }

    isConnected.value = false;
    isDeviceConnected.value = false;
    return false;
  }

  /// Request runtime permissions for Bluetooth and Location
  Future<bool> requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        if (await Permission.bluetoothScan.isGranted && await Permission.bluetoothConnect.isGranted) {
          return true;
        }

        Map<Permission, PermissionStatus> statuses = await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.locationWhenInUse,
        ].request();

        return statuses[Permission.bluetoothScan]?.isGranted == true &&
            statuses[Permission.bluetoothConnect]?.isGranted == true;
      }
      return true;
    } catch (e) {
      debugPrint("Permission error: $e");
      return false;
    }
  }

  /// Check whether device Bluetooth hardware is enabled
  Future<bool> isBluetoothEnabled() async {
    try {
      return await flutterBlueClassicPlugin.isEnabled;
    } catch (_) {
      return false;
    }
  }

  /// Send TSPL / PRN string directly to the connected printer (from Reliver)
  Future<bool> printTsplString(String tsplCommand) async {
    if (bluetoothConnection == null || !isConnected.value) {
      // Attempt auto-reconnect if connection was lost
      final reconnected = await autoConnect();
      if (!reconnected || bluetoothConnection == null) {
        statusMessage.value = 'Bluetooth connection is not established.';
        return false;
      }
    }

    try {
      bluetoothConnection?.writeString(tsplCommand);
      await bluetoothConnection?.output.allSent;

      // Stability interval delay (from Reliver) to allow printer to complete label
      // and prevent Bluetooth buffer overflow
      await Future.delayed(const Duration(milliseconds: 600));
      return true;
    } catch (e) {
      debugPrint("Printing error: $e");
      statusMessage.value = 'Printing error: $e';
      return false;
    }
  }

  /// Send TSPL auto-detect / calibration command to calibrate gap sensor
  Future<bool> calibratePrinter() async {
    return await printTsplString('GAPDETECT\r\n');
  }

  /// Send raw bytes to connected printer
  Future<bool> printRawBytes(List<int> bytes) async {
    if (bluetoothConnection == null || !isConnected.value) {
      final reconnected = await autoConnect();
      if (!reconnected || bluetoothConnection == null) return false;
    }

    try {
      bluetoothConnection?.output.add(Uint8List.fromList(bytes));
      await bluetoothConnection?.output.allSent;
      await Future.delayed(const Duration(milliseconds: 600));
      return true;
    } catch (e) {
      debugPrint("Printing raw bytes error: $e");
      return false;
    }
  }

  /// Updates onlinePrinters list, keeping connected device at top
  void _updateOnlinePrinters() {
    final Set<BluetoothDevice> all = {...scanResults};
    if (connectedDevice.value != null) {
      all.add(connectedDevice.value!);
    }

    final list = all.where((d) => d.name != null && d.name!.trim().isNotEmpty).toList();

    // Prioritize connected device at top
    if (connectedDevice.value != null) {
      list.removeWhere((d) => d.address == connectedDevice.value!.address);
      list.insert(0, connectedDevice.value!);
    }
    onlinePrinters.assignAll(list);
  }
}
