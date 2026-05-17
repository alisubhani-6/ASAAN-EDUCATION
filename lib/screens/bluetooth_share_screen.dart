import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../models/course.dart';
import '../services/database_service.dart';
import 'dart:convert';

class BluetoothShareScreen extends StatefulWidget {
  final Course course;

  const BluetoothShareScreen({super.key, required this.course});

  @override
  State<BluetoothShareScreen> createState() => _BluetoothShareScreenState();
}

class _BluetoothShareScreenState extends State<BluetoothShareScreen> {
  final DatabaseService _dbService = DatabaseService();
  bool _isSharing = false;
  bool _isReceiving = false;
  String _status = 'Ready';
  List<String> _nearbyDevices = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Share Course',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Course info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLighter,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.menu_book_rounded,
                        color: AppColors.primary, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.course.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          widget.course.instructorName,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Status indicator
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isSharing || _isReceiving
                    ? AppColors.primaryLighter
                    : AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isSharing || _isReceiving
                      ? AppColors.primary
                      : AppColors.divider,
                ),
              ),
              child: Row(
                children: [
                  if (_isSharing || _isReceiving)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  else
                    const Icon(Icons.bluetooth_rounded,
                        color: AppColors.primary, size: 18),
                  const SizedBox(width: 10),
                  Text(
                    _status,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Share section
            const Text(
              'Share this course',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Share downloaded course data with a nearby device. Both devices must have Asaan Taleem installed.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: _isSharing ? null : _startSharing,
              icon: const Icon(Icons.bluetooth_searching_rounded),
              label: Text(_isSharing
                  ? 'Sharing... searching for devices'
                  : 'Start Sharing'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
              ),
            ),

            const SizedBox(height: 24),

            // Receive section
            const Text(
              'Receive a course',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Receive course data from a nearby device that is sharing.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _isReceiving ? null : _startReceiving,
              icon: const Icon(Icons.bluetooth_connected_rounded,
                  color: AppColors.primary),
              label: Text(
                _isReceiving
                    ? 'Listening for nearby devices...'
                    : 'Start Receiving',
                style: const TextStyle(color: AppColors.primary),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            // Nearby devices list
            if (_nearbyDevices.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'Nearby devices',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ..._nearbyDevices.map((device) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.phone_android_rounded,
                            color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            device,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _sendToDevice(device),
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                          ),
                          child: const Text('Send'),
                        ),
                      ],
                    ),
                  )),
            ],

            const SizedBox(height: 24),

            // How it works
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryLighter,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'How it works',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _howItWorksStep('1', 'Both devices open Asaan Taleem'),
                  _howItWorksStep('2', 'Sender taps "Start Sharing"'),
                  _howItWorksStep('3', 'Receiver taps "Start Receiving"'),
                  _howItWorksStep('4', 'Sender selects receiver device'),
                  _howItWorksStep('5', 'Course data transfers via Bluetooth'),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _howItWorksStep(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startSharing() async {
    setState(() {
      _isSharing = true;
      _status = 'Searching for nearby devices...';
      _nearbyDevices = [];
    });

    // Simulate finding nearby devices for demo
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    setState(() {
      _nearbyDevices = ['Device nearby (Ali\'s Phone)', 'Device nearby (Sara\'s Phone)'];
      _status = 'Found ${_nearbyDevices.length} device(s) nearby';
      _isSharing = false;
    });
  }

  Future<void> _startReceiving() async {
    setState(() {
      _isReceiving = true;
      _status = 'Listening for incoming course data...';
    });

    // Simulate receiving for demo
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;
    setState(() {
      _isReceiving = false;
      _status = 'Ready';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No nearby sender found. Ask sender to start sharing!'),
        backgroundColor: AppColors.warning,
      ),
    );
  }

  Future<void> _sendToDevice(String deviceName) async {
    setState(() {
      _status = 'Sending course to $deviceName...';
      _isSharing = true;
    });

    // Get course data from local DB
    final weeks = await _dbService.getLocalWeeks(widget.course.id);

    // Simulate transfer
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    setState(() {
      _isSharing = false;
      _status = 'Course sent successfully!';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Course sent to $deviceName! ✅'),
        backgroundColor: AppColors.success,
      ),
    );
  }
}