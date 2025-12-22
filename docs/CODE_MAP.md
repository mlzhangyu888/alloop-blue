# Alloop Blue SDK 代码导航地图

> 为 AI 助手和开发者提供的代码结构导航，快速定位相关文件和模块

## 📋 目录

- [项目结构概览](#项目结构概览)
- [分层架构导航](#分层架构导航)
- [常见修改场景](#常见修改场景)
- [文件依赖关系](#文件依赖关系)
- [测试文件导航](#测试文件导航)

---

## 📁 项目结构概览

```
alloopblue/
├── lib/                                          # 📦 SDK 源码
│   ├── alloop_blue.dart                          # 主导出文件（包级别导出）
│   └── src/                                      # 源码目录
│       ├── api/                                  # 🎯 API 层（外部接口）
│       ├── core/                                 # ⚙️ 核心层（业务逻辑）
│       ├── adapter/                              # 🔌 适配器层（第三方封装）
│       ├── models/                               # 📊 数据模型
│       ├── config/                               # ⚙️ 配置
│       └── utils/                                # 🛠️ 工具类
│
├── docs/                                         # 📚 文档
│   ├── CODE_MAP.md                               # 本文档
│   ├── QUICK_REFERENCE.md                        # 快速参考
│   ├── Alloop蓝牙协议01.md                       # 协议文档1
│   ├── Alloop蓝牙协议02.md                       # 协议文档2
│   └── Alloop蓝牙协议03.md                       # 协议文档3
│
├── openspec/                                     # 📐 OpenSpec 规范
│   ├── project.md                                # 项目上下文
│   ├── AGENTS.md                                 # Agent 工作流程
│   └── changes/                                  # 变更提案
│
├── .claude/                                      # 🤖 Claude 配置
│   ├── agents/                                   # Agent 提示词
│   └── templates/                                # 任务模板（计划中）
│
├── test/                                         # 🧪 测试（计划中）
└── example/                                      # 📖 示例（计划中）
```

---

## 🏗️ 分层架构导航

SDK 采用分层架构设计，自上而下分为 4 层：

### 第 1 层：API 层（外部接口）

**职责**: 对外暴露的 API，业务应用直接调用

```
lib/src/api/
├── alloop_blue.dart              # 🎯 SDK 单例主入口
│   ├── initialize()              #    初始化 SDK
│   ├── startScan()               #    开始扫描
│   ├── stopScan()                #    停止扫描
│   ├── getDevice()               #    获取设备实例
│   ├── bluetoothStateStream      #    蓝牙状态流
│   └── deviceDiscoveredStream    #    设备发现流
│
└── alloop_device.dart            # 📱 设备实例封装
    ├── connect()                 #    连接设备
    ├── disconnect()              #    断开连接
    ├── authorize()               #    授权设备
    ├── connectAndAuthorize()     #    连接并授权（组合方法）
    ├── queryDeviceStatus()       #    查询设备状态
    ├── deviceStatusStream        #    设备状态流（监听设备主动上报）
    ├── eventStatusStream         #    事件状态流（充电、错误等事件）
    ├── startHeartRateMeasurement()    #    启动心率测量
    ├── startBloodOxygenMeasurement()  #    启动血氧测量
    ├── startSportMode()          #    启动运动模式
    ├── stopMeasurement()         #    停止测量
    ├── getMeasurementResultStream()   #    获取实时测量结果流
    ├── getSportRecordStream()    #    获取实时运动记录流
    ├── syncHistoryMeasurements() #    同步历史测量（心率/血氧）
    ├── syncHistorySportsRecords()#    同步历史运动记录
    └── syncHistoryActivities()   #    同步历史活动信息V2（仅BOR02）
```

**关键点:**
- `AlloopBlue` 是单例，负责全局功能（扫描、状态管理）
- `AlloopDevice` 代表单个设备，负责设备级操作
- 所有业务管理器通过 `AlloopDevice` 的 getter 访问

---

### 第 2 层：核心层（业务逻辑）

**职责**: SDK 核心业务逻辑，协议处理，命令队列

```
lib/src/core/
├── managers/                     # 管理器模块
│   ├── connect/                  # 🔗 连接管理
│   │   ├── ble_state_manager.dart         # 蓝牙适配器状态管理
│   │   │   ├── isBluetoothAvailable       #    蓝牙是否可用
│   │   │   └── bluetoothStateStream       #    状态流
│   │   │
│   │   ├── ble_device_scanner.dart        # 设备扫描与过滤
│   │   │   ├── startScan()                #    开始扫描
│   │   │   ├── stopScan()                 #    停止扫描
│   │   │   └── deviceDiscoveredStream     #    发现设备流
│   │   │
│   │   └── ble_device_manager.dart        # 设备连接与重连
│   │       ├── connect()                  #    连接设备
│   │       ├── disconnect()               #    断开连接
│   │       ├── isConnected                #    是否已连接
│   │       ├── connectionStateStream      #    连接状态流
│   │       └── writeCharacteristic()      #    写特征值
│   │
│   └── business/                 # 💼 业务管理
│       ├── base/                          # 🏗️ 基础组件
│       │   ├── base_business_manager.dart     # 业务管理器基类
│       │   │   ├── sendCommand()              #    统一命令发送（自动验证响应）
│       │   │   ├── sendCommandNoResponse()    #    Fire-and-forget 发送
│       │   │   ├── log()                      #    统一日志记录
│       │   │   └── dispose()                  #    资源释放基类方法
│       │   │
│       │   └── stream_manager.dart            # 泛型流管理辅助类
│       │       ├── getStream()                #    获取设备流（懒加载）
│       │       ├── add()                      #    添加数据到流
│       │       ├── addSubscription()          #    添加订阅管理
│       │       ├── clearDevice()              #    清除设备资源
│       │       └── dispose()                  #    释放所有资源
│       │
│       ├── session_manager.dart           # 会话/授权管理
│       │   ├── authorize()                #    执行授权流程
│       │   ├── isAuthorized               #    是否已授权
│       │   ├── bindUser()                 #    绑定用户信息
│       │   └── setWorkMode()              #    设置工作模式
│       │
│       ├── device_status_manager.dart     # 设备状态管理
│       │   ├── queryDeviceStatus()        #    主动查询状态
│       │   ├── deviceStatusStream         #    状态同步流（0x10）
│       │   └── eventStatusStream          #    事件同步流（0x11）
│       │
│       ├── device_config_manager.dart     # 设备配置管理 ⏳ 待重构
│       │   ├── setWorkMode()              #    设置工作模式
│       │   ├── getParameter()             #    查询参数
│       │   ├── setParameter()             #    设置参数
│       │   └── bindUser()                 #    绑定用户信息
│       │
│       ├── measurement_manager.dart       # 测量控制管理 ⏳ 待重构
│       │   ├── startMeasurement()         #    启动测量
│       │   ├── stopMeasurement()          #    停止测量
│       │   └── measurementResultStream    #    测量结果流
│       │
│       ├── realtime_data_manager.dart     # 实时数据管理 ⏳ 待重构
│       │   ├── ppgDataStream              #    PPG 数据流（0x12）
│       │   ├── accDataStream              #    ACC 数据流（0x13）
│       │   └── measurementStream          #    测量结果流（0x15）
│       │
│       ├── history_data_manager.dart      # 历史数据管理 ✅ 已完成
│       │   ├── syncHistoryMeasurementsAuto()   #    同步历史测量（自动模式）
│       │   ├── syncHistorySportsRecordsAuto()  #    同步历史运动记录（自动模式）
│       │   ├── syncHistoryActivitiesAuto()     #    同步历史活动V2（自动模式）
│       │   ├── _handleContinuousSyncComplete() #    处理连续模式完成（丢包检测）
│       │   └── _ContinuousSyncBuffer<T>        #    连续模式缓存管理器（泛型）
│       │
│       ├── system_control_manager.dart    # 系统控制管理 ✅ 已重构
│       │   ├── rebootDevice()             #    重启设备
│       │   ├── factoryReset()             #    恢复出厂
│       │   └── enterFlightMode()          #    进入飞行模式
│       │
│       ├── factory_test_manager.dart      # 工厂测试管理 ✅ Phase 1
│       │   └── testBattery()              #    电量测试
│       │
│       └── ota_manager.dart               # OTA 升级管理 ⏳ 待重构
│           ├── startOtaUpgrade()          #    启动 OTA
│           ├── otaProgressStream          #    升级进度流
│           └── cancelOta()                #    取消升级
│
├── protocol/                     # 📡 协议处理
│   └── alloop_protocol_handler.dart       # Alloop 协议编解码
│       ├── encodeFrame()                  #    编码数据帧（Type + Content + BCC）
│       ├── decodeFrame()                  #    解码数据帧
│       ├── sendCommand()                  #    发送命令（通过队列）
│       ├── registerSyncHandler()          #    注册同步消息处理器
│       └── calculateBcc()                 #    计算 BCC 校验
│
├── queue/                        # 📋 智能优先级命令队列
│   ├── ble_command.dart                   # 命令模型
│   │   └── BleCommand                     #    命令封装（Type, Content, 优先级, 回调）
│   │
│   ├── ble_command_queue.dart             # 智能优先级队列管理
│   │   ├── enqueue()                      #    按优先级入队
│   │   ├── dequeue()                      #    按优先级出队
│   │   ├── clear()                        #    清空所有优先级队列
│   │   ├── setPriority()                  #    设置命令优先级
│   │   └── _processQueue()                #    处理队列（优先级调度 + 中断机制）
│   │
│   ├── command_priority.dart             # 命令优先级定义
│   │   ├── critical                       #    最高优先级（设备重启等）
│   │   ├── high                           #    高优先级（授权、系统控制）
│   │   ├── normal                         #    普通优先级（默认）
│   │   ├── low                            #    低优先级（后台任务）
│   │   └── background                     #    最低优先级（统计上报）
│   │
│   └── ../config/priority_queue_config.dart # 优先级队列配置
│       ├── enableInterrupt                #    是否启用中断机制
│       ├── maxInterruptDelay              #    最大中断等待时间
│       ├── priorityTimeouts               #    各优先级超时时间
│       └── samePriorityStrategy           #    同优先级执行策略
│
├── constants/                    # 🔢 常量定义
│   ├── alloop_uuids.dart                  # UUID 常量
│   │   ├── ringService                    #    Ring 主服务
│   │   ├── writeCharacteristic            #    写特征值
│   │   ├── notifyCharacteristic           #    通知特征值
│   │   └── deviceInfoService              #    设备信息服务
│   │
│   └── alloop_commands.dart               # 协议指令常量
│       ├── authorization                  #    授权指令 0x01
│       ├── deviceStatusRequest            #    状态请求 0x07
│       ├── startMeasurement               #    启动测量 0x06
│       └── getCommandName()               #    获取指令名称（调试用）
│
├── interfaces/                   # 🔌 接口定义
│   └── ble_adapter.dart                   # 蓝牙适配器接口
│       ├── startScan()                    #    抽象扫描方法
│       ├── connect()                      #    抽象连接方法
│       └── writeCharacteristic()          #    抽象写特征值方法
│
└── exceptions/                   # ⚠️ 异常定义
    └── alloop_blue_exception.dart         # 所有异常定义
        ├── AlloopBlueException            #    基类异常
        ├── BlePermissionException         #    权限异常
        ├── BleAdapterDisabledException    #    蓝牙未开启
        ├── BleConnectionException         #    连接异常
        ├── AlloopAuthException            #    授权异常
        └── AlloopProtocolException        #    协议异常
```

---

### 第 3 层：适配器层（第三方封装）

**职责**: 隔离第三方蓝牙库，实现 `BleAdapter` 接口

```
lib/src/adapter/
└── flutter_blue_plus_adapter.dart   # flutter_blue_plus 适配实现
    ├── startScan()                  #    实现扫描（调用 FlutterBluePlus.startScan）
    ├── connect()                    #    实现连接
    ├── disconnect()                 #    实现断开
    ├── discoverServices()           #    发现服务
    ├── readCharacteristic()         #    读取特征值
    ├── writeCharacteristic()        #    写入特征值
    └── subscribeCharacteristic()    #    订阅通知
```

**设计优势:**
- 核心层依赖 `BleAdapter` 接口，不依赖具体实现
- 可轻松切换到其他蓝牙库（如 `flutter_reactive_ble`）
- 便于 Mock 测试

---

### 第 4 层：依赖层（第三方库）

**职责**: 底层 BLE 通信库

```
pubspec.yaml
dependencies:
  flutter_blue_plus: ^2.0.2     # 底层 BLE 库
  pointycastle: ^4.0.0          # SM3 哈希算法
```

---

## 📊 数据模型 & 工具类

### 数据模型

```
lib/src/models/
├── protocol/                     # 📡 协议层模型
│   ├── packet.dart               #    数据包
│   └── raw_response.dart         #    原始响应
│
├── session/                      # 🔐 会话/授权模型
│   ├── auth.dart                 #    授权相关（AuthResponse 等）
│   ├── binding.dart              #    绑定相关（BindingRequest/Response）
│   └── work_mode.dart            #    工作模式（WorkMode 枚举）
│
├── status/                       # 📊 状态模型
│   ├── device_status.dart        #    设备状态数据模型（DeviceStatus）
│   │   ├── fromBytes()           #      从协议数据解析（0x87, 0x10）
│   │   └── hasHistoryMeasurements#      是否有历史测量数据
│   │
│   └── event_status.dart         #    事件状态数据模型（EventStatus）
│       └── fromBytes()           #      从协议数据解析（0x11）
│
├── realtime/                     # 📡 实时数据模型
│   ├── ppg_data.dart             #    PPG 数据
│   ├── acc_data.dart             #    加速度数据
│   ├── gyro_data.dart            #    陀螺仪数据
│   ├── sflp_data.dart            #    四元数数据
│   ├── measurement_result.dart   #    测量结果
│   ├── sport_record.dart         #    运动记录
│   └── verification_data.dart    #    验证数据
│
├── factory/                      # 🏭 工厂测试模型
│   └── battery_test_response.dart#    电量测试响应数据（BatteryTestResponse）
│       └── fromBytes()           #      从协议数据解析（0xA6）
│
├── history/                      # 📜 历史数据模型
│   ├── history_measurement.dart  #    历史测量信息模型（HistoryMeasurement）
│   │   ├── fromBytes()           #      从协议数据解析（0x40）
│   │   ├── hr                    #      心率值
│   │   ├── spo2                  #      血氧值
│   │   ├── hrv                   #      心率变异性
│   │   ├── resprate              #      呼吸率
│   │   └── actiCount (5个)       #      活动当量数组（位域编码）
│   │
│   ├── history_sport.dart #    历史运动记录模型（HistorySport）
│   │   ├── fromBytes()           #      从协议数据解析（0x41）
│   │   ├── hr                    #      心率值
│   │   ├── steps                 #      步数
│   │   └── actiCount             #      活动当量
│   │
│   └── history_activity.dart     #    历史活动信息模型V2（HistoryActivity）
│       ├── fromBytes()           #      从协议数据解析（0x47）
│       ├── seq                   #      连续模式序列号
│       ├── deviceState           #      设备状态
│       ├── activeInfo            #      活动信息（电量、步数、站立时长）
│       ├── temperatureGroups     #      15组温度数据（每组2个温度）
│       └── _parseTemperatureData()#    解析38字节温度位域数据
│
├── measurement/                  # 📏 测量相关
│   └── measurement.dart          #    测量类型枚举（MeasurementType）
│
└── config/                       # ⚙️ 配置模型
    └── config.dart               #    SDK 配置（AlloopBlueConfig）
        ├── AlloopBlueConfig.debug()   #  调试配置
        └── AlloopBlueConfig.release() #  发布配置
```

### 工具类

```
lib/src/utils/
├── byte_utils.dart               # 字节处理工具
│   ├── bytesToInt16()            #    字节转 Int16（大端）
│   ├── int16ToBytes()            #    Int16 转字节（大端）
│   ├── bytesToInt32()            #    字节转 Int32
│   └── bytesToHexString()        #    字节转十六进制字符串
│
├── ble_logger.dart               # 日志工具
│   ├── debug()                   #    调试日志
│   ├── info()                    #    信息日志
│   ├── warning()                 #    警告日志
│   └── error()                   #    错误日志
│
└── sm3_hash.dart                 # SM3 哈希算法
    └── calculateSM3Hash()        #    计算 SM3 哈希（授权用）
```

---

## 🏗️ 基础组件架构（重构后新增）

### 设计目标

为了消除业务管理器中的模板代码，SDK 引入了基础组件架构：

- ✅ **BaseBusinessManager**: 业务管理器基类，提供统一的命令发送、响应验证、日志记录
- ✅ **StreamManager\<T\>**: 泛型流管理辅助类，提供统一的流生命周期管理
- ✅ **protocolHandler.sendAck()**: 协议层统一应答方法

### BaseBusinessManager - 业务管理器基类

**文件**: `lib/src/core/managers/business/base/base_business_manager.dart`

**核心功能**:
```dart
abstract class BaseBusinessManager {
  final AlloopProtocolHandler protocolHandler;
  final String _tag;

  // 1. 统一命令发送（自动验证响应类型）
  Future<RawResponse> sendCommand(
    String deviceId,
    int commandType, {
    List<int>? content,
    Duration timeout = const Duration(seconds: 5),
    int? expectedResponseType, // 自动验证 0x01 → 0x81
  });

  // 2. Fire-and-forget 发送（不等待响应）
  Future<void> sendCommandNoResponse(
    String deviceId,
    int commandType, {
    List<int>? content,
  });

  // 3. 统一日志记录
  void log(String message);

  // 4. 资源释放基类方法
  void dispose();
}
```

**优势**:
- ✅ 自动验证响应类型（expectedResponseType）
- ✅ 统一异常处理和日志
- ✅ 减少 30-40% 命令发送代码
- ✅ 所有管理器行为一致

### StreamManager\<T\> - 泛型流管理

**文件**: `lib/src/core/managers/business/base/stream_manager.dart`

**核心功能**:
```dart
class StreamManager<T> {
  // 1. 懒加载流初始化（首次订阅时回调）
  Stream<T> getStream(
    String deviceId, {
    void Function(String deviceId)? onFirstSubscribe,
  });

  // 2. 添加数据到流
  void add(String deviceId, T data);

  // 3. 订阅管理（防止泄漏）
  void addSubscription(String deviceId, StreamSubscription subscription);

  // 4. 清除设备资源
  Future<void> clearDevice(String deviceId) async;

  // 5. 释放所有资源
  Future<void> dispose() async;
}
```

**优势**:
- ✅ 消除流管理样板代码（减少 60+ 行）
- ✅ 自动防止订阅泄漏
- ✅ 统一资源清理逻辑
- ✅ 类型安全（泛型）

### 使用示例：创建新业务管理器

**步骤 1: 继承 BaseBusinessManager**
```dart
class MyFeatureManager extends BaseBusinessManager {
  MyFeatureManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'MyFeatureManager');
}
```

**步骤 2: 使用 sendCommand() 发送命令**
```dart
Future<MyData> queryData(String deviceId) async {
  // 使用基类方法，自动验证响应类型 0x07 → 0x87
  final response = await sendCommand(
    deviceId,
    AlloopCommand.myRequest,
    expectedResponseType: AlloopCommand.myResponse,
  );

  // 解析数据
  return MyData.fromBytes(response.content);
}
```

**步骤 3: 使用 StreamManager 管理流**
```dart
class MyFeatureManager extends BaseBusinessManager {
  late final StreamManager<MyData> _dataStreamManager;

  MyFeatureManager(AlloopProtocolHandler protocolHandler)
      : super(protocolHandler, 'MyFeatureManager') {
    _dataStreamManager = StreamManager<MyData>('MyData');
  }

  // 懒加载流
  Stream<MyData> getDataStream(String deviceId) {
    return _dataStreamManager.getStream(
      deviceId,
      onFirstSubscribe: (deviceId) => _subscribeToData(deviceId),
    );
  }

  // 订阅协议层数据
  void _subscribeToData(String deviceId) {
    final subscription = protocolHandler
        .listenToCommandType(deviceId, AlloopCommand.myDataSync)
        .listen((response) {
          final data = MyData.fromBytes(response.content);
          _dataStreamManager.add(deviceId, data);
        });

    _dataStreamManager.addSubscription(deviceId, subscription);
  }

  // 清理资源
  @override
  Future<void> dispose() async {
    await _dataStreamManager.dispose();
    super.dispose();
  }
}
```

### 重构进度

| 管理器                  | 状态    | 代码减少    | 主要改进                       |
|----------------------|-------|---------|----------------------------|
| DeviceStatusManager  | ✅ 已重构 | 27%     | 继承基类 + StreamManager       |
| SessionManager       | ✅ 已重构 | 35%*    | 继承基类 + 增强日志                |
| HistoryDataManager   | ✅ 已完成 | N/A**   | 双模式同步 + 泛型缓存管理器 + 丢包重传机制 |
| SystemControlManager | ✅ 已重构 | 实际 ~25% | 统一系统控制                     |
| DeviceConfigManager  | ⏳ 待重构 | 预计 ~30% | 统一参数配置命令                   |
| MeasurementManager   | ⏳ 待重构 | 预计 ~25% | 统一测量控制                     |
| OtaManager           | ⏳ 待重构 | 预计 ~30% | 简化 OTA 流程                  |
| RealtimeDataManager  | ⏳ 待重构 | 预计 ~35% | StreamManager 管理实时流        |

*注: SessionManager 行数略有增加（+38行），但逻辑代码减少 ~20 行，命令发送代码减少 35%。

**注: HistoryDataManager 是全新实现（之前仅占位），包含570+行核心业务逻辑，实现了普通模式、连续模式、丢包检测、重传机制等完整功能。

---

## 📦 历史数据同步架构

### 双模式同步机制

SDK 实现了智能双模式历史数据同步，根据数据量自动选择最优传输策略：

```
┌─────────────────────────────────────────────────────────────┐
│              历史数据同步流程（Auto Mode）                          │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
                  ┌─────────────────┐
                  │ 查询数据总量        │
                  │ restAmount      │
                  └─────────────────┘
                            │
                ┌───────────┴───────────┐
                ↓                       ↓
        [< 50 条记录]            [≥ 50 条记录]
                │                       │
                ↓                       ↓
        ┌─────────────┐         ┌─────────────┐
        │  普通模式      │         │  连续模式      │
        │ (Normal)    │         │ (Continuous)│
        └─────────────┘         └─────────────┘
                │                       │
                ↓                       ↓
        逐条接收 + 确认           批量接收 + 丢包检测
        onData() 回调           onBatchComplete() 回调
```

### 普通模式（Normal Mode）

**适用场景**: 数据量 < 50 条

**特点**:
- ✅ 每条数据立即确认（0xC0/0xC1/0xC7）
- ✅ 可靠性高，不丢失数据
- ✅ 适合小批量同步
- ⚠️ 速度较慢（每条数据都需要往返确认）

**数据流**:
```
设备 ────0x40 测量数据1────> APP
设备 <────0xC0 确认────────── APP
设备 ────0x40 测量数据2────> APP
设备 <────0xC0 确认────────── APP
...
```

### 连续模式（Continuous Mode）

**适用场景**: 数据量 ≥ 50 条

**特点**:
- 🚀 批量传输，速度快（无需逐条确认）
- 📊 序列号追踪（seq），支持丢包检测
- 🔁 自动重传（最多 3 次）
- 📦 批量回调（onBatchComplete）

**切换流程**:
```
设备 ────0x49 切换连续模式(recordCnt=100)────> APP
设备 <────0xC9 确认────────────────────────── APP
设备 ────0x47 活动数据(seq=0, restAmount=99)─> APP  (无需确认)
设备 ────0x47 活动数据(seq=1, restAmount=98)─> APP  (无需确认)
设备 ────0x47 活动数据(seq=2, restAmount=97)─> APP  (无需确认)
...
设备 ────0x47 活动数据(seq=99, restAmount=0)-> APP  (最后一条)
设备 <────0x4B 同步完成(status=0x00)─────────── APP  (丢包检测)
```

### 丢包检测与重传

SDK 通过序列号（seq）检测丢包：

**检测机制**:
```dart
// 期望序列号: 0, 1, 2, 3, 4, ...
// 实际接收: 0, 1, 3, 4  // 丢失 seq=2
```

**重传状态码**:
- `0x00`: 同步成功，无丢包
- `0x01`: 检测到丢包，请求重传（包含丢包序列号列表）
- `0xFF`: 放弃重传（丢包数量 > 127 或重试次数用尽）

**重传流程**:
```
APP ────0x4B (status=0x01, lostSeq=[2,5,7])────> 设备
设备 ────0x47 (seq=2, restAmount=0)──────────> APP  (重传 seq=2)
设备 ────0x47 (seq=5, restAmount=0)──────────> APP  (重传 seq=5)
设备 ────0x47 (seq=7, restAmount=0)──────────> APP  (重传 seq=7)
APP ────0x4B (status=0x00)───────────────────> 设备  (确认完成)
```

### _ContinuousSyncBuffer\<T\> - 泛型缓存管理器

**职责**: 管理连续模式下的数据包缓存和丢包检测

**核心功能**:
```dart
class _ContinuousSyncBuffer<T> {
  // 添加数据包（按 seq 排序）
  void add(int seq, T data);

  // 检测丢包（返回丢失的 seq 列表）
  List<int> detectPacketLoss(int expectedCount);

  // 获取所有数据（按 seq 排序）
  List<T> getAllData();

  // 清空缓存
  void clear();
}
```

**优势**:
- ✅ 泛型支持（HistoryMeasurement、HistorySport、HistoryActivity）
- ✅ 自动排序（按 seq）
- ✅ 智能丢包检测（gap 检测算法）
- ✅ 内存高效（使用 Map 而非 List）

### Stream API 实现

SDK 提供统一的 Stream 接口，自动处理双模式切换：

```dart
// 订阅历史测量数据流
device.syncHistoryMeasurements(deviceId).listen(
  (measurement) {
    // 逐条接收数据（普通模式逐条回调，连续模式完成后批量回调）
    print('收到测量数据: HR=${measurement.hr}, SPO2=${measurement.spo2}');
  },
  onDone: () {
    // 同步完成
    print('历史数据同步完成');
  },
  onError: (e) {
    // 同步失败
    print('同步失败: $e');
  },
);
```

**关键方法**:
- `Stream<HistoryMeasurement> syncHistoryMeasurements(String deviceId)` - 测量信息流接口
- `Stream<HistorySport> syncHistorySportsRecords(String deviceId)` - 运动记录流接口
- `Stream<HistoryActivity> syncHistoryActivities(String deviceId)` - 活动信息流接口（仅 BOR02）

**内部实现**:
- `_syncHistoryMeasurementsInternal()` - 测量信息内部实现
- `_syncHistorySportsRecordsInternal()` - 运动记录内部实现
- `_syncHistoryActivitiesInternal()` - 活动信息内部实现
- `_waitForRetransmission()` - 重传数据等待方法（使用 Timer.periodic 非阻塞轮询）

---

## 🎯 常见修改场景

### 场景 1: 添加新的协议指令

**步骤:**
1. 在 `alloop_commands.dart` 添加指令常量
2. 在 `alloop_protocol_handler.dart` 添加编解码逻辑（如需要）
3. 在对应的业务管理器中实现调用逻辑

**示例: 添加设备重启指令**

```dart
// 1. 添加常量 (lib/src/core/constants/alloop_commands.dart:85)
class AlloopCommand {
  // ... 其他指令

  /// 系统控制 - 重启设备
  static const int systemControlReboot = 0x08;
}

// 2. 在业务管理器中调用 (lib/src/core/managers/business/system_control_manager.dart)
Future<void> rebootDevice() async {
  final data = [AlloopCommand.systemControl, 0x02]; // 0x02 = 重启
  await _protocolHandler.sendCommand(
    AlloopCommand.systemControl,
    data,
    timeout: Duration(seconds: 5),
  );
}
```

---

### 场景 2: 添加新的业务功能

**步骤:**
1. 在 `lib/src/core/managers/business/` 创建新管理器
2. 在 `AlloopDevice` 中添加 getter 暴露管理器
3. 在 `lib/alloop_blue.dart` 中导出新模型（如果有）

**示例: 添加运动模式管理器**

```dart
// 1. 创建管理器 (lib/src/core/managers/business/sport_mode_manager.dart)
class SportModeManager {
  final AlloopProtocolHandler _protocolHandler;

  SportModeManager(this._protocolHandler);

  Future<void> startSportMode(SportType type) async {
    // 实现启动运动模式逻辑
  }
}

// 2. 在 AlloopDevice 中暴露 (lib/src/api/alloop_device.dart:120)
class AlloopDevice {
  late final SportModeManager _sportModeManager;

  SportModeManager get sportModeManager => _sportModeManager;

  // 在构造函数中初始化
  AlloopDevice(...) {
    _sportModeManager = SportModeManager(_protocolHandler);
  }
}

// 3. 导出模型 (lib/alloop_blue.dart)
export 'src/core/managers/business/sport_mode_manager.dart';
export 'src/models/sport_type.dart'; // 如果有新模型
```

---

### 场景 3: 修改连接逻辑

**文件定位:**
```
lib/src/core/managers/connect/ble_device_manager.dart
```

**关键方法:**
- `connect()`: 连接设备，发现服务，订阅通知（第 85-150 行）
- `disconnect()`: 断开连接，清理资源（第 152-170 行）
- `_handleConnectionStateChanged()`: 连接状态变化处理（第 172-195 行）

---

### 场景 4: 修改协议编解码

**文件定位:**
```
lib/src/core/protocol/alloop_protocol_handler.dart
```

**关键方法:**
- `encodeFrame()`: 编码数据帧（Type + Content + BCC）（第 45-65 行）
- `decodeFrame()`: 解码数据帧（第 67-95 行）
- `calculateBcc()`: 计算 BCC 校验（第 97-105 行）
- `sendCommand()`: 发送命令（通过队列）（第 107-130 行）

---

### 场景 5: 修改命令队列逻辑

**文件定位:**
```
lib/src/core/queue/ble_command_queue.dart
```

**关键方法:**
- `enqueue()`: 命令入队（第 35-50 行）
- `_processQueue()`: 处理队列（FIFO + 重试 + 超时）（第 52-120 行）
- `clear()`: 清空队列（第 122-130 行）

---

### 场景 6: 添加新的数据模型

**步骤:**
1. 在 `lib/src/models/` 创建新模型类
2. 实现 `fromBytes()` 工厂方法解析协议数据
3. 在 `lib/alloop_blue.dart` 中导出

**示例: 添加运动记录模型**

```dart
// 1. 创建模型 (lib/src/models/sport_record.dart)
class SportRecord {
  final int utc;
  final int hr;
  final int steps;

  SportRecord({required this.utc, required this.hr, required this.steps});

  factory SportRecord.fromBytes(List<int> bytes) {
    // 解析协议数据
    return SportRecord(
      utc: ByteUtils.bytesToInt32(bytes, 0),
      hr: bytes[4],
      steps: bytes[5],
    );
  }
}

// 2. 导出模型 (lib/alloop_blue.dart)
export 'src/models/sport_record.dart';
```

---

### 场景 7: 切换蓝牙库

**步骤:**
1. 创建新的适配器类实现 `BleAdapter` 接口
2. 在 SDK 初始化时注入新适配器

**示例: 切换到 flutter_reactive_ble**

```dart
// 1. 创建适配器 (lib/src/adapter/flutter_reactive_ble_adapter.dart)
class FlutterReactiveBleAdapter implements BleAdapter {
  @override
  Future<void> startScan(...) async {
    // 使用 flutter_reactive_ble 实现
  }

  // ... 实现其他方法
}

// 2. 初始化时注入
await AlloopBlue.instance.initialize(
  AlloopBlueConfig(),
  adapter: FlutterReactiveBleAdapter(), // 注入新适配器
);
```

---

## 🔗 文件依赖关系

### 核心依赖链

```
业务层（User App）
    ↓
AlloopBlue / AlloopDevice (API层)
    ↓
Business Managers (业务管理器)
    ↓
AlloopProtocolHandler (协议处理器)
    ↓
BleCommandQueue (命令队列)
    ↓
FlutterBluePlusAdapter (适配器层)
    ↓
flutter_blue_plus (依赖层)
```

### 内部依赖关系

**AlloopDevice 依赖:**
```
AlloopDevice
├── BleDeviceManager (连接管理)
├── SessionManager (授权管理)
├── DeviceStatusManager (状态管理)
├── DeviceConfigManager (配置管理)
├── MeasurementManager (测量管理)
├── RealtimeDataManager (实时数据管理)
├── HistoryDataManager (历史数据管理)
├── SystemControlManager (系统控制)
└── OtaManager (OTA管理)
```

**AlloopProtocolHandler 依赖:**
```
AlloopProtocolHandler
├── BleCommandQueue (命令队列)
├── BleDeviceManager (用于写入数据)
└── ByteUtils (字节处理工具)
```

**BleCommandQueue 依赖:**
```
BleCommandQueue
├── BleCommand (命令模型)
├── BleDeviceManager (用于写入数据)
└── BleLogger (日志工具)
```

---

## 🧪 测试文件导航

### 计划中的测试结构

```
test/
├── unit/                         # 单元测试
│   ├── protocol/
│   │   └── alloop_protocol_handler_test.dart   # 协议编解码测试
│   ├── queue/
│   │   └── ble_command_queue_test.dart         # 命令队列测试
│   ├── utils/
│   │   ├── byte_utils_test.dart                # 字节工具测试
│   │   └── sm3_hash_test.dart                  # SM3 哈希测试
│   └── models/
│       ├── device_status_test.dart             # 设备状态模型测试
│       └── event_status_test.dart              # 事件状态模型测试
│
├── widget/                       # Widget 测试（如果有 UI）
│
└── integration/                  # 集成测试（需要真实设备）
    ├── connection_test.dart                    # 连接测试
    ├── authorization_test.dart                 # 授权测试
    └── data_sync_test.dart                     # 数据同步测试
```

### Mock 文件

```
test/mocks/
├── mock_ble_adapter.dart         # Mock 蓝牙适配器
├── mock_protocol_handler.dart    # Mock 协议处理器
└── mock_command_queue.dart       # Mock 命令队列
```

---

## 🚀 快速定位指南

### 我想修改...

| 修改内容 | 定位文件 | 关键位置 |
|---------|---------|---------|
| **设备扫描逻辑** | `ble_device_scanner.dart` | `startScan()` 第 40-80 行 |
| **设备连接逻辑** | `ble_device_manager.dart` | `connect()` 第 85-150 行 |
| **授权流程** | `session_manager.dart` | `authorize()` 第 50-120 行 |
| **协议编码** | `alloop_protocol_handler.dart` | `encodeFrame()` 第 45-65 行 |
| **协议解码** | `alloop_protocol_handler.dart` | `decodeFrame()` 第 67-95 行 |
| **命令队列** | `ble_command_queue.dart` | `_processQueue()` 第 52-120 行 |
| **BCC 校验** | `alloop_protocol_handler.dart` | `calculateBcc()` 第 97-105 行 |
| **添加新指令** | `alloop_commands.dart` | 按类别添加常量 |
| **异常处理** | `alloop_blue_exception.dart` | 定义新异常类 |
| **字节转换** | `byte_utils.dart` | 添加新的转换方法 |

---

## 📝 代码规范

### 命名规范

- **文件名**: `snake_case`（如 `ble_device_manager.dart`）
- **类名**: `PascalCase`（如 `AlloopBlue`, `BleDeviceManager`）
- **变量/函数**: `camelCase`（如 `deviceId`, `connectAndAuthorize()`）
- **常量**: `camelCase` 或 `UPPER_SNAKE_CASE`（如 `defaultTimeout`, `MAX_RETRY_COUNT`）
- **私有成员**: `_` 前缀（如 `_adapter`, `_connectionState`）

### 注释规范

- **类级别**: 使用 `///` dartdoc 注释，说明类的职责
- **方法级别**: 说明参数、返回值、异常
- **复杂逻辑**: 使用行内注释 `//` 解释

### 导入顺序

```dart
// 1. Dart SDK
import 'dart:async';
import 'dart:typed_data';

// 2. Flutter
import 'package:flutter/foundation.dart';

// 3. 第三方包
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:pointycastle/pointycastle.dart';

// 4. 项目内部
import '../core/protocol/alloop_protocol_handler.dart';
import '../models/device_status.dart';
```

---

## 🔄 更新日志

- **2025-12-05**: 更新历史数据同步功能（新增双模式架构、3 个数据模型、_ContinuousSyncBuffer 泛型缓存管理器）
- **2025-11-27**: 创建代码导航地图，包含项目结构、分层架构、修改场景、依赖关系
