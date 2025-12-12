## ADDED Requirements
### Requirement: Device information retrieval
The SDK SHALL read the Bluetooth Device Information Service (UUID 0x180A) after a device is connected to obtain manufacturerName (0x2A29), serialNumber (0x2A25), firmwareVersion (0x2A26), hardwareVersion (0x2A27), and systemId/MAC (0x2A23), cache the result per device, and expose it via a public API.

#### Scenario: Read succeeds after connect
- **WHEN** the app connects to a device
- **THEN** the SDK reads the above characteristics once, caches the result, and updates the device MAC with the System ID value
- **AND** the SDK provides a method to fetch the cached DeviceInfo without forcing another read unless requested
