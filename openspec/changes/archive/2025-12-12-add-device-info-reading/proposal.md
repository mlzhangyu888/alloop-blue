# Change: 添加设备信息读取与公开接口

## Why
当前 SDK 仅在连接时读取 MAC，缺少产品型号、序列号、固件版本、硬件版本等信息，无法为后续授权、调试和设备识别提供完整的设备信息。

## What Changes
- 新增 DeviceInfo 数据模型与 0x180A 设备信息读取能力（2A29/2A25/2A26/2A27/2A23）
- 连接后自动解析并缓存设备信息，使用 System ID 更新内部 MAC
- 收敛接口：AlloopDevice 暴露设备信息获取方法，隐藏对 BleDevice 的直接暴露

## Impact
- 影响规格：device-info
- 影响代码：连接管理、AlloopDevice API、数据模型导出
