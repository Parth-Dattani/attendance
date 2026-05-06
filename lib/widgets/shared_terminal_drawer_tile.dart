import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/utils/shared_preferences_helper.dart';
import 'package:flutter/material.dart';

/// Device modes for company phones (admin drawer). Only one “active” mode at a time.
class DeviceAttendanceModeTiles extends StatefulWidget {
  const DeviceAttendanceModeTiles({super.key});

  @override
  State<DeviceAttendanceModeTiles> createState() =>
      _DeviceAttendanceModeTilesState();
}

class _DeviceAttendanceModeTilesState extends State<DeviceAttendanceModeTiles> {
  bool _sharedTerminal = false;
  bool _companyKiosk = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await sharedPreferencesHelper.retrievePrefBoolData(
        kPrefSharedTerminalLogout);
    final k = await sharedPreferencesHelper.retrievePrefBoolData(
        kPrefCompanyKiosk);
    if (mounted) {
      setState(() {
        _sharedTerminal = t;
        _companyKiosk = k;
        _ready = true;
      });
    }
  }

  Future<void> _setSharedTerminal(bool on) async {
    setState(() {
      _sharedTerminal = on;
      if (on) _companyKiosk = false;
    });
    await sharedPreferencesHelper.storeBoolPrefData(
        kPrefSharedTerminalLogout, on);
    if (on) {
      await sharedPreferencesHelper.storeBoolPrefData(
          kPrefCompanyKiosk, false);
    }
  }

  Future<void> _setCompanyKiosk(bool on) async {
    setState(() {
      _companyKiosk = on;
      if (on) _sharedTerminal = false;
    });
    await sharedPreferencesHelper.storeBoolPrefData(kPrefCompanyKiosk, on);
    if (on) {
      await sharedPreferencesHelper.storeBoolPrefData(
          kPrefSharedTerminalLogout, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const ListTile(
        leading: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('Loading…'),
      );
    }
    return Column(
      children: [
        SwitchListTile(
          dense: true,
          secondary:
              Icon(Icons.smartphone_outlined, color: ColorsConfig.appColor),
          title: const Text('Shared phone (each employee logs in)'),
          subtitle: const Text(
            'After each check-in/out, sign out so the next person uses their own login.',
            style: TextStyle(fontSize: 11),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          value: _sharedTerminal,
          activeThumbColor: ColorsConfig.appColor,
          onChanged: (v) => _setSharedTerminal(v),
        ),
        SwitchListTile(
          dense: true,
          secondary: Icon(Icons.storefront_outlined,
              color: ColorsConfig.appColor),
          title: const Text('Company kiosk (no employee login)'),
          subtitle: const Text(
            'Admin stays signed in. Employees pick name or smart face scan; face matches their profile.',
            style: TextStyle(fontSize: 11),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          value: _companyKiosk,
          activeThumbColor: ColorsConfig.appColor,
          onChanged: (v) => _setCompanyKiosk(v),
        ),
      ],
    );
  }
}
