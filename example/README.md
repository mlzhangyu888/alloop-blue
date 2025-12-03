# Alloop Blue SDK 示例应用

这是一个完整的示例应用，展示如何使用 Alloop Blue SDK 的所有功能。

## 功能列表

### 1. 设备扫描与连接
- 扫描附近的 Alloop 设备
- 查看设备信息（设备名称、RSSI、MAC 地址）
- 连接设备并自动完成授权
- 连接状态实时监控

### 2. 设备详情 ✨ 重构
- **快速信息栏**：一目了然查看设备关键信息（电量、步数、温度、电压）
- **功能分类入口**：清晰的功能分组导航
  - 测量功能：心率、血氧、运动模式、算法验证
  - 设备管理：状态监控、工厂测试
- **Bottom Sheet 设计**：
  - 设备详情（MAC、固件版本、序列号、硬件版本）
  - 授权响应信息（完整的设备状态数据）
- **连接状态卡片**：实时显示连接状态和授权状态

### 3. 设备状态监控 ⭐ 新增
- **专用监控页面**：独立的设备状态监控界面
- **主动查询**：手动刷新查询当前设备状态
- **实时监听**：自动接收设备主动上报的状态更新
- **事件监听**：监听设备事件（充电、错误、硬件故障等）
- **历史数据标志**：显示是否有未同步的历史数据

### 4. 测量功能 ✨ 全新设计
- **测量总览页**：统一的测量功能入口
  - 正常模式测量（心率、血氧、运动模式）
  - 工厂模式测量（算法验证）

- **心率测量**：
  - 启动/停止心率测量
  - 实时显示心率值、置信度
  - 显示 HRV 数据（VLF、LF、HF、RR间期）
  - 显示 8Hz 心率数据

- **血氧测量**：
  - 启动/停止血氧测量
  - 实时显示血氧值
  - 显示 AC/DC、PI 指标

- **运动模式**：
  - 支持 5 种运动类型（户外跑步、户外步行、室内跑步、户外骑行、室内动感单车）
  - 实时运动记录（心率、步数、活动当量）
  - 自定义超时时间（0.5-8 小时）

- **算法验证**（工厂模式）：
  - 心率算法验证
  - 血氧算法验证
  - 血氧免心率验证
  - 实时显示验证数据

### 5. 工厂测试
- 电量测试（查询电池电压、电量等级）
- ADC 校准（⚠️ 危险操作，仅生产线使用）
- 充电电流设置（⚠️ 危险操作，仅生产线使用）

## 使用指南

### 快速开始

1. **扫描设备**
   - 打开应用，进入设备扫描页
   - 点击"扫描"按钮开始扫描
   - 等待发现 Alloop 设备
   - 点击设备卡片连接

2. **查看设备详情**
   - 连接成功后自动跳转到设备详情页
   - **快速信息栏**：查看电量、步数、温度、电压等关键信息
   - **功能分类卡片**：选择要使用的功能
   - **底部表单**：点击"设备详情"或"授权响应"查看完整信息

3. **设备状态监控** ⭐ 推荐
   - 在设备详情页，点击"设备状态监控"
   - **主动查询**：点击刷新按钮查询最新状态
   - **实时监听**：自动接收设备主动上报的状态更新
   - **事件监听**：实时显示设备事件（充电、错误等）

4. **测量功能**
   - 在设备详情页，点击"测量功能"
   - 选择测量类型：
     - **心率测量**：实时心率、HRV、8Hz 数据
     - **血氧测量**：实时血氧、AC/DC、PI 指标
     - **运动模式**：选择运动类型，查看实时运动数据
     - **算法验证**（工厂模式）：心率/血氧算法验证

5. **工厂测试**
   - 在设备详情页，点击"工厂测试"
   - 查询电池电压和电量等级
   - ⚠️ 谨慎使用 ADC 校准和充电电流设置

### 测量流程示例

#### 示例 1：心率测量 + 实时数据监听

**UI 操作**：
1. 进入设备详情页 → 点击"测量功能"
2. 选择"心率测量"
3. 点击"启动测量"按钮
4. 页面自动显示实时心率数据（心率值、置信度、HRV 数据、8Hz 心率）

**代码实现**：
```dart
// 1. 启动心率测量
await device.startHeartRateMeasurement();

// 2. 监听实时测量结果
device.getMeasurementResultStream().listen((result) {
  if (result.type == 0x00) { // 心率数据
    print('心率: ${result.hr} bpm');
    print('置信度: ${result.hrConf}/15');
    print('HRV VLF: ${result.hrvVlf}');
    print('HRV LF: ${result.hrvLf}');
    print('HRV HF: ${result.hrvHf}');
    print('8Hz 心率: ${result.hz8Hr} bpm');
  }
});
```

#### 示例 2：血氧测量 + 实时数据监听

**UI 操作**：
1. 进入设备详情页 → 点击"测量功能"
2. 选择"血氧测量"
3. 点击"启动测量"按钮
4. 页面自动显示实时血氧数据（血氧值、AC/DC、PI 指标）

**代码实现**：
```dart
// 1. 启动血氧测量
await device.startBloodOxygenMeasurement();

// 2. 监听实时测量结果
device.getMeasurementResultStream().listen((result) {
  if (result.type == 0x01) { // 血氧数据
    print('血氧: ${result.spo2}%');
    print('红外 AC: ${result.acIr}');
    print('红外 PI: ${result.piIr}');
    print('红光 AC: ${result.acRl}');
    print('红光 PI: ${result.piRl}');
  }
});
```

#### 示例 3：运动模式 + 实时运动记录

**UI 操作**：
1. 进入设备详情页 → 点击"测量功能"
2. 选择"运动模式"
3. 选择运动类型（如户外跑步）
4. 设置超时时间（如 4 小时）
5. 点击"启动"按钮
6. 页面自动显示实时运动数据（心率、步数、活动当量）

**代码实现**：
```dart
// 1. 启动运动模式（户外跑步，超时 4 小时）
await device.startSportMode(
  SportType.outdoorRunning,
  timeoutHours: 4.0,
);

// 2. 监听实时运动记录
device.getSportRecordStream().listen((record) {
  print('心率: ${record.hr} bpm');
  print('步数: ${record.steps}');
  print('活动当量: ${record.actiCount}');
  print('置信度: ${record.conf}/15');
});
```

#### 示例 4：算法验证（工厂模式）

**UI 操作**：
1. 进入设备详情页 → 点击"测量功能"
2. 选择"算法验证"
3. 选择验证类型（心率验证、血氧验证、血氧免心率验证）
4. 点击"启动验证"按钮
5. 页面自动显示实时验证数据

**代码实现**：
```dart
// 启动心率算法验证
await device.startFactoryHeartRateVerification();

// 监听验证测量结果
device.getMeasurementResultStream().listen((result) {
  if (result.type == 0x10) { // 心率验证数据
    print('心率: ${result.hr} bpm');
    print('置信度: ${result.hrConf}/15');
  }
});
```

## 项目结构

```
example/
├── lib/
│   ├── main.dart                                      # 应用入口
│   ├── pages/
│   │   ├── scan_page.dart                             # 扫描页面
│   │   │
│   │   ├── device_detail/                             # 设备详情页面 ✨ 重构
│   │   │   ├── device_detail_page.dart                #   主页面
│   │   │   └── widgets/
│   │   │       ├── quick_info_bar.dart                #   快速信息栏（电量、步数、温度、电压）
│   │   │       ├── function_category_card.dart        #   功能分类卡片
│   │   │       ├── function_button.dart               #   功能按钮组件
│   │   │       ├── device_detail_sheet.dart           #   设备详情 Bottom Sheet
│   │   │       ├── auth_response_sheet.dart           #   授权响应 Bottom Sheet
│   │   │       ├── connection_card.dart               #   连接状态卡片
│   │   │       ├── device_info_card.dart              #   设备信息卡片
│   │   │       └── device_status_card.dart            #   设备状态卡片
│   │   │
│   │   ├── device_status_monitor/                     # 设备状态监控 ⭐ 新增
│   │   │   └── device_status_monitor_page.dart        #   独立的状态监控页面
│   │   │
│   │   ├── measurements/                              # 测量功能模块 ✨ 全新设计
│   │   │   ├── measurement_overview_page.dart         #   测量总览页（入口）
│   │   │   ├── common/
│   │   │   │   └── measurement_control_card.dart      #   通用测量控制卡片
│   │   │   │
│   │   │   ├── heart_rate/                            #   心率测量
│   │   │   │   ├── heart_rate_measurement_page.dart
│   │   │   │   └── widgets/
│   │   │   │       └── measurement_result_card.dart   #     实时心率数据卡片
│   │   │   │
│   │   │   ├── blood_oxygen/                          #   血氧测量
│   │   │   │   ├── blood_oxygen_measurement_page.dart
│   │   │   │   └── widgets/
│   │   │   │       └── blood_oxygen_result_card.dart  #     实时血氧数据卡片
│   │   │   │
│   │   │   ├── sport_mode/                            #   运动模式
│   │   │   │   ├── sport_mode_page.dart
│   │   │   │   └── widgets/
│   │   │   │       └── sport_record_card.dart         #     实时运动记录卡片
│   │   │   │
│   │   │   └── algorithm_verification/                #   算法验证（工厂模式）
│   │   │       ├── algorithm_verification_page.dart   #     算法验证入口
│   │   │       ├── heart_rate_verification/           #     心率验证
│   │   │       │   ├── heart_rate_verification_page.dart
│   │   │       │   └── widgets/
│   │   │       │       └── heart_rate_verification_card.dart
│   │   │       ├── blood_oxygen_verification/         #     血氧验证
│   │   │       │   ├── blood_oxygen_verification_page.dart
│   │   │       │   └── widgets/
│   │   │       │       └── blood_oxygen_verification_card.dart
│   │   │       └── blood_oxygen_without_hr_verification/  #  血氧免心率验证
│   │   │           ├── blood_oxygen_without_hr_verification_page.dart
│   │   │           └── widgets/
│   │   │               └── blood_oxygen_without_hr_verification_card.dart
│   │   │
│   │   └── factory_test/                              # 工厂测试页面
│   │       ├── factory_test_page.dart
│   │       └── widgets/
│   │           └── battery_test_card.dart             #   电量测试卡片
│   │
│   └── utils/
│       └── snack_bar_utils.dart                       # 提示工具
└── ...
```

## 核心 API 使用

### 1. 设备状态监控 ⭐ 推荐优先使用

```dart
final device = AlloopBlue.instance.getDevice(deviceId);

// 主动查询设备状态
final status = await device.queryDeviceStatus();
print('电量: ${status.batteryLevel}%');
print('步数: ${status.steps}');
print('温度A: ${status.tempA}°C');
print('设备状态: ${status.deviceState}'); // Idle, Wearing, Measuring 等

// 监听设备状态同步（设备主动上报）
device.deviceStatusStream.listen((status) {
  print('设备状态更新: 电量=${status.batteryLevel}%, 步数=${status.steps}');
});

// 监听设备事件（充电、错误、硬件故障等）
device.eventStatusStream.listen((event) {
  if (event.errorCode != 0) {
    print('设备错误: ${event.errorCode}');
  }
  if (event.events != 0) {
    print('设备事件: ${event.events}');
  }
});
```

### 2. 测量控制

```dart
final device = AlloopBlue.instance.getDevice(deviceId);

// 启动心率测量
await device.startHeartRateMeasurement();

// 启动血氧测量
await device.startBloodOxygenMeasurement();

// 启动运动模式
await device.startSportMode(
  SportType.outdoorRunning,
  timeoutHours: 4.0,
);

// 停止测量
await device.stopMeasurement();
```

### 3. 实时数据监听

```dart
final device = AlloopBlue.instance.getDevice(deviceId);

// 监听实时测量结果（心率/血氧）
device.getMeasurementResultStream().listen((result) {
  if (result.type == 0x00) {
    // 心率数据
    print('心率: ${result.hr} bpm, HRV: ${result.hrvVlf}');
  } else if (result.type == 0x01) {
    // 血氧数据
    print('血氧: ${result.spo2}%');
  }
});

// 监听实时运动记录
device.getSportRecordStream().listen((record) {
  print('心率: ${record.hr} bpm, 步数: ${record.steps}');
});

// 监听实时 PPG 数据（工厂模式）
device.getPpgDataStream().listen((ppgData) {
  // 处理 PPG 数据
});

// 监听实时 ACC 数据（工厂模式）
device.getAccDataStream().listen((accData) {
  // 处理加速度数据
});
```

## 注意事项

### 1. 测量约束

- ⚠️ 如果当前处于运动模式，则点测（心率/血氧）不生效
- ⚠️ 运动模式下停止测量会退出运动模式
- ⚠️ 蓝牙断开后会自动停止点测模式和 OSAS 监测
- ⚠️ 运动模式超时时间范围：0.5-8 小时，以 0.5 小时为单位

### 2. 实时数据流

- 📊 实时数据需要先启动对应的测量模式
- 📊 PPG 和 ACC 数据采用分帧传输，SDK 自动完成重组
- 📊 算法验证数据仅在工厂模式下有效
- 📊 使用 StreamBuilder 监听数据更新，自动处理 UI 刷新
- 📊 测量结果包含详细的 HRV 数据、8Hz 心率、AC/DC、PI 等指标

### 3. 工厂测试

- ⚠️ 电量测试默认查询（testCommand=0x00）是安全的
- 🚨 ADC 校准（0x01）和充电电流设置（0x02）是危险指令，请谨慎使用
- 🏭 工厂测试功能需要设备处于工厂模式
- ⚠️ 仅在生产线或实验室环境中使用危险指令

### 4. UI 设计

- ✨ 采用 Bottom Sheet 设计，查看详细信息无需跳转页面
- ✨ 快速信息栏提供关键信息的一目了然查看
- ✨ 功能分类入口，清晰的功能导航
- ✨ 实时数据卡片自动更新，无需手动刷新

### 5. 权限处理

- **Android 12+**：需要 `BLUETOOTH_SCAN` 和 `BLUETOOTH_CONNECT` 权限
- **Android 12-**：需要 `ACCESS_FINE_LOCATION` 权限
- **iOS**：需要在 Info.plist 中声明蓝牙使用说明

## 常见问题

### Q1: 为什么看不到实时数据？

**A**: 请确保：
1. 已启动对应的测量模式（在测量总览页选择功能并启动）
2. 设备连接正常且授权成功
3. 实时数据卡片会自动刷新，无需手动操作
4. 如果仍看不到数据，尝试重新启动测量

### Q2: 如何查看设备详细信息？

**A**: 在设备详情页：
1. **快速信息栏**：一目了然查看电量、步数、温度、电压
2. **设备详情 Sheet**：点击底部"设备详情"按钮查看 MAC、固件版本、序列号、硬件版本
3. **授权响应 Sheet**：点击底部"授权响应"按钮查看完整的设备状态数据

### Q3: PPG 数据如何解析？

**A**: PPG 数据包含多个采样点，每个采样点有 4 路 LED 信号：
- `ledG`：绿光
- `ledGAmb`：绿光环境光
- `ledRedAmb`：红光环境光
- `ledIr`：红外光

SDK 已自动完成分帧数据的重组，直接使用 `PpgData` 即可。

### Q4: 运动模式超时时间如何设置？

**A**: 超时时间范围 0.5-8 小时，以 0.5 小时为单位：
- `timeoutHours: 0.5` → 30 分钟
- `timeoutHours: 4.0` → 4 小时（推荐）
- `timeoutHours: 8.0` → 8 小时（最大值）

### Q5: 如何区分心率测量和血氧测量的数据？

**A**: `MeasurementResult` 有 `type` 字段：
- `type == 0x00`：心率测量结果（包含 HRV、8Hz 心率等）
- `type == 0x01`：血氧测量结果（包含 AC/DC、PI 等）
- `type == 0x10`：心率算法验证（工厂模式）
- `type == 0x11`：血氧算法验证（工厂模式）

### Q6: 如何使用算法验证功能？

**A**: 算法验证仅在工厂模式下有效：
1. 在设备详情页点击"测量功能"
2. 选择"算法验证"
3. 选择验证类型（心率验证、血氧验证、血氧免心率验证）
4. 点击"启动验证"
5. 查看实时验证数据

## 更多资源

- [SDK 文档](../README.md)
- [架构设计](../docs/alloop_blue%20SDK架构设计方案.md)
- [协议文档](../docs/Alloop蓝牙协议01.md)

## 版权信息

Copyright © 2024 Alloop. All rights reserved.
