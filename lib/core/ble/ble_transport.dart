import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:esp_provisioning_ble/esp_provisioning_ble.dart';

class BleTransport implements ProvTransport {
  final BluetoothDevice peripheral;
  final String serviceUUID;
  final Map<String, String> nuLookup;
  final Map<String, String> lockupTable;
  late List<BluetoothService> services;

  BleTransport(this.peripheral,
      {this.serviceUUID = '',
      this.nuLookup = const {},
      this.lockupTable = const {}}) {
    services = [];
  }

  @override
  Future<bool> connect() async {
    try {
      await peripheral.connect(autoConnect: false);
      services = await peripheral.discoverServices();
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> disconnect() async {
    try {
      await peripheral.disconnect();
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> checkConnect() async {
    return true; // Simple check, or real check
  }

  @override
  Future<Uint8List> sendReceive(String epName, Uint8List data) async {
    String? characteristicUUID;

    // Check lookups
    if (nuLookup.containsKey(epName)) {
      characteristicUUID = nuLookup[epName];
    } else if (lockupTable.containsKey(epName)) {
      characteristicUUID = lockupTable[epName];
    }

    if (characteristicUUID != null) {
      for (var service in services) {
        for (var charac in service.characteristics) {
          if (charac.uuid.toString().toLowerCase().contains(characteristicUUID.toLowerCase())) {
            await charac.write(data, withoutResponse: false);
            final value = await charac.read();
            return Uint8List.fromList(value);
          }
        }
      }
    }

    // Fallback: Read characteristic user description (UUID 0x2901)
    for (var service in services) {
      for (var charac in service.characteristics) {
        for (var desc in charac.descriptors) {
          if (desc.uuid.toString().toUpperCase().contains("2901")) {
            final descValue = await desc.read();
            final descString = utf8.decode(descValue);
            if (descString == epName) {
              await charac.write(data, withoutResponse: false);
              final value = await charac.read();
              return Uint8List.fromList(value);
            }
          }
        }
      }
    }

    throw Exception("Characteristic for endpoint $epName not found.");
  }
}
