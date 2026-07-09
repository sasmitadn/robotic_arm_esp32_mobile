import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_joystick/flutter_joystick.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MaterialApp(
    home: RobotArmController(),
    debugShowCheckedModeBanner: false,
  ));
}

class RobotArmController extends StatefulWidget {
  const RobotArmController({super.key});

  @override
  State<RobotArmController> createState() => _RobotArmControllerState();
}

class _RobotArmControllerState extends State<RobotArmController> {
  List<BluetoothDevice> scannedDevices = [];
  BluetoothDevice? selectedDevice;
  BluetoothCharacteristic? writeCharacteristic;

  bool isConnecting = false;
  bool isConnected = false;
  bool _isJoystickActive = false;

  String activeTab = 'BT';
  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("RobotArm/Command");

  String lastBaseCmd = 'BS';
  String lastArmCmd = 'AS';

  @override
  void initState() {
    super.initState();
    _initAndRequestPermissions();
  }

  Future<void> _initAndRequestPermissions() async {
    await [
      Permission.bluetooth, Permission.bluetoothScan,
      Permission.bluetoothConnect, Permission.location,
    ].request();
    _scanDevices();
  }

  void _scanDevices() {
    setState(() {
      scannedDevices.clear();
      selectedDevice = null;
    });

    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));

    FlutterBluePlus.scanResults.listen((results) {
      if (mounted) {
        setState(() {
          scannedDevices = results.map((r) => r.device).toList();
          if (scannedDevices.isNotEmpty && selectedDevice == null) {
            selectedDevice = scannedDevices.first;
          }
        });
      }
    });
  }

  void _connect() async {
    if (selectedDevice == null) return;
    FlutterBluePlus.stopScan();

    setState(() => isConnecting = true);
    try {
      await selectedDevice!.connect(autoConnect: false, license: License.nonprofit);

      // Cari Service dan Characteristic BLE yang bisa di-write
      List<BluetoothService> services = await selectedDevice!.discoverServices();
      for (BluetoothService service in services) {
        for (BluetoothCharacteristic char in service.characteristics) {
          if (char.properties.write || char.properties.writeWithoutResponse) {
            writeCharacteristic = char;
            break;
          }
        }
      }

      setState(() {
        isConnected = true;
        isConnecting = false;
      });

      // Pantau status koneksi agar UI update jika terputus
      selectedDevice!.connectionState.listen((BluetoothConnectionState state) {
        if (state == BluetoothConnectionState.disconnected && mounted) {
          setState(() {
            isConnected = false;
            writeCharacteristic = null;
          });
        }
      });
    } catch (e) {
      setState(() => isConnecting = false);
      debugPrint('Koneksi Gagal: $e');
    }
  }

  void _disconnect() async {
    if (selectedDevice != null) {
      await selectedDevice!.disconnect();
    }
    setState(() {
      isConnected = false;
      writeCharacteristic = null;
    });
  }

  void _sendCommand(String command) async {
    if (activeTab == 'BT' && isConnected && writeCharacteristic != null) {
      List<int> bytes = utf8.encode('$command\n');
      // Gunakan withoutResponse: true agar pengiriman dari joystick tidak lag
      await writeCharacteristic!.write(bytes, withoutResponse: true);
    } else if (activeTab == 'ONLINE') {
      _dbRef.set(command);
    }
  }

  void _sendWiFiConfig() async {
    if (isConnected && writeCharacteristic != null) {
      String ssid = _ssidController.text.trim();
      String pass = _passController.text.trim();
      if (ssid.isNotEmpty) {
        String data = 'WIFI:$ssid;$pass\n';
        List<int> bytes = utf8.encode(data);
        await writeCharacteristic!.write(bytes, withoutResponse: true);
        // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WiFi Config Sent to ESP32')));
      }
    }
  }

  @override
  void dispose() {
    _disconnect();
    _ssidController.dispose();
    _passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Robot Arm - SasmitaDn', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: _isJoystickActive
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildSoftCard(child: _buildBluetoothSection()),
              const SizedBox(height: 20),

              _buildFullWidthTabs(),
              const SizedBox(height: 20),

              if (isConnected && activeTab == 'ONLINE')
                _buildSoftCard(child: _buildWiFiConfigSection()),

              if (isConnected || activeTab == 'ONLINE') ...[
                const SizedBox(height: 40),
                _buildJoystick(),
                const SizedBox(height: 50),
                _buildClawControls(),
                const SizedBox(height: 40),
              ]
            ],
          ),
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSoftCard({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildBluetoothSection() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.blue, Colors.blue]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bluetooth, color: Colors.white),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<BluetoothDevice>(
                    isExpanded: true,
                    value: selectedDevice,
                    hint: const Text("Pilih Perangkat"),
                    // Menggunakan advName, platformName, atau remoteId jika nama kosong
                    items: scannedDevices.map((d) {
                      String name = d.advName.isNotEmpty ? d.advName : (d.platformName.isNotEmpty ? d.platformName : d.remoteId.str);
                      // String name = d.platformName.isNotEmpty ? d.platformName : d.remoteId.str;
                      return DropdownMenuItem(value: d, child: Text(name));
                    }).toList(),
                    onChanged: (val) => setState(() => selectedDevice = val),
                  ),
                ),
              ),
              IconButton(icon: const Icon(Icons.refresh, color: Colors.grey), onPressed: _scanDevices),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: isConnected ? Colors.red : Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: isConnecting ? null : (isConnected ? _disconnect : _connect),
                  child: isConnecting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(isConnected ? 'Disconnect' : 'Connect', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFullWidthTabs() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          _buildTabItem('Bluetooth', 'BT'),
          _buildTabItem('Firebase', 'ONLINE'),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, String value) {
    bool isActive = activeTab == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => activeTab = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: isActive ? const LinearGradient(colors: [Colors.blue, Colors.blue]) : null,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.white : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWiFiConfigSection() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Setup WiFi ESP32', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          TextField(controller: _ssidController, decoration: const InputDecoration(labelText: 'SSID', isDense: true)),
          const SizedBox(height: 10),
          TextField(controller: _passController, decoration: const InputDecoration(labelText: 'Password', isDense: true), obscureText: true),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _sendWiFiConfig,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade400,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: const Text('Kirim ke ESP32', style: TextStyle(color: Colors.white),),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildJoystick() {
    return Listener(
        onPointerDown: (_) => setState(() => _isJoystickActive = true),
        onPointerUp: (_) => setState(() => _isJoystickActive = false),
        onPointerCancel: (_) => setState(() => _isJoystickActive = false),
        child: Joystick(
          stick: Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Colors.blue, Colors.blue]),
              boxShadow: [BoxShadow(color: Colors.purple.withValues(alpha: 0.3), blurRadius: 10, spreadRadius: 2)],
            ),
          ),
          base: Container(
            width: 180, height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade100,
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
          ),
          listener: (details) {
            double dx = details.x;
            double dy = details.y;

            String newBase = 'BS';
            String newArm = 'AS';

            if (dx == 0 && dy == 0) {
              newBase = 'BS';
              newArm = 'AS';
            } else {
              if (dx.abs() > dy.abs()) {
                if (dx > 0.3) {
                  newBase = 'BR';
                } else if (dx < -0.3) {
                  newBase = 'BF';
                }
              } else {
                if (dy > 0.3) { newArm = 'AF'; }
                else if (dy < -0.3) { newArm = 'AR'; }
              }
            }

            if (newBase != lastBaseCmd) {
              _sendCommand(newBase);
              lastBaseCmd = newBase;
            }
            if (newArm != lastArmCmd) {
              _sendCommand(newArm);
              lastArmCmd = newArm;
            }
          },
        )
    );
  }

  Widget _buildClawControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ShrinkButton(
          label: 'Buka Capit',
          icon: Icons.open_in_full_rounded,
          onTapDown: () => _sendCommand('CF'),
          onTapUp: () => _sendCommand('CS'),
        ),
        ShrinkButton(
          label: 'Tutup Capit',
          icon: Icons.close_fullscreen_rounded,
          onTapDown: () => _sendCommand('CR'),
          onTapUp: () => _sendCommand('CS'),
        ),
      ],
    );
  }
}

class ShrinkButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;

  const ShrinkButton({super.key, required this.label, required this.icon, required this.onTapDown, required this.onTapUp});

  @override
  State<ShrinkButton> createState() => _ShrinkButtonState();
}

class _ShrinkButtonState extends State<ShrinkButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        widget.onTapDown();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTapUp();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        widget.onTapUp();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.85 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.blue, Colors.blue],
                ),
                boxShadow: [
                  BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
                ],
              ),
              child: Icon(widget.icon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),
            Text(widget.label, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
          ],
        ),
      ),
    );
  }
}