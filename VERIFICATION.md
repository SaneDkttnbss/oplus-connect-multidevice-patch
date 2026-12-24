# Verification Notes

Test date: 2026-12-24 (UTC+8)
Environment: Windows x64, O+ Connect `17.100.15`, PowerShell 5.1 elevation path + PowerShell 7 tooling.

Devices used (identifiers removed):
- Phone: realme GT7 (device_type 8), connected first.
- Tablet: OPPO Pad 6 / TB375FC (OPD2601, ColorOS 16, device_type 10), connected second.
- PC: O+ Connect `17.100.15` with both patches applied.

## Multi-device connectivity

- PC UI simultaneously showed phone "已连接" and tablet "已连接".
- No single-device conflict dialog appeared after the patch.
- PC core log showed both devices connected and no `policy_conflict_res` conflict entry for the tablet.
- Service `O+Connect Service` remained `Running`.

## Screen synergy v2

Connection order: phone first, tablet second (the order that originally broke tablet screen synergy).

| Check | Result |
|---|---|
| `switchStatus` for phone | Resolved with phone `deviceId`; phone model unchanged |
| `switchStatus` for tablet | Resolved with tablet `deviceId`; tablet model reported as `OPD2601` |
| PC UI tablet card | Shows "屏幕协同" entry |
| Tablet-initiated screen synergy / mouse-keyboard sharing | `screen_synergy` fallback selected tablet; `available:1000`; start succeeded |
| Phone during tablet screen synergy | Stayed connected; connection count remained 2 |

Representative log lines (sanitized):

```text
switchStatus <phone_id> ... "PhoneModel":"RMX6688" ...
switchStatus <pad_id>   ... "PhoneModel":"OPD2601" ...
screen_synergy: fallback deviceId=<pad_id>, connectedCount=2
available:1000
emit START_SCREEN_SHARE to renderer, deviceId: <pad_id>
start mouse-keyboard share success
```

## Apply / revert validation

- `-Check` detects original and patched states using whole-file hashes and block bytes.
- `-Revert` restores both files to their original SHA256 (`devicespace.exe` and `app.asar`) and the service/client restart.
- Re-running apply from original state produces the patched SHA256 values and both devices reconnect.
- Applying to an already patched installation reports `当前补丁已全部生效，无需重复打补丁` and exits 0.
- Unknown version/bytes abort without writing.
- `apply.bat` and `restore.bat` exit automatically when finished; elevated child PowerShell window runs hidden.