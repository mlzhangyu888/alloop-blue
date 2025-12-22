# Project Context

## Purpose

Alloop Blue SDK 是一个基于 flutter_blue_plus 封装的企业级低功耗蓝牙（BLE）SDK，专门针对 Alloop 蓝牙协议优化。

**项目目标：**
- 提供简洁易用的 API，简化 Alloop 设备的蓝牙通信
- 封装复杂的 BLE 底层操作和 Alloop 协议细节
- 实现可靠的设备连接、授权、数据交互和命令队列管理
- 支持跨平台（iOS 和 Android）的蓝牙通信

## Tech Stack

### 核心框架
- **Flutter**: ^3.3.0 - 跨平台移动应用开发框架
- **Dart**: ^3.9.0 - 编程语言

### 主要依赖
- **flutter_blue_plus**: ^2.0.2 - 底层 BLE 通信库
- **pointycastle**: ^4.0.0 - 加密库（用于 SM3 哈希算法）

### 开发工具
- **flutter_lints**: ^5.0.0 - Dart/Flutter 代码规范检查
- **flutter_test**: SDK 内置 - 单元测试框架（计划使用）

## Project Conventions

### Code Style

#### 命名规范
- **文件命名**: 使用 snake_case（如 `ble_device_manager.dart`）
- **类名**: 使用 PascalCase（如 `AlloopBlue`, `BleDeviceManager`）
- **变量/函数**: 使用 camelCase（如 `deviceId`, `connectAndAuthorize()`）
- **常量**: 使用 camelCase（如 `defaultTimeout`）或 UPPER_SNAKE_CASE for static const
- **私有成员**: 使用下划线前缀（如 `_adapter`, `_connectionState`）

#### 代码组织
- **包导出结构**: 按类别组织（API、Models、Utils、Exceptions、Constants）
- **注释语言**: 使用中文注释和文档字符串
- **导入顺序**: Dart SDK → Flutter → 第三方包 → 项目内部
- **忽略规则**: 在文件顶部使用 `// ignore_for_file:` 声明（如 `unnecessary_library_name`）

#### 格式规范
- 使用 `flutter_lints` 包的默认规则
- 遵循 Effective Dart 指南
- 优先使用表达式体（`=>`）用于简单函数
- 使用尾随逗号提高格式化效果

### Architecture Patterns

#### 分层架构（自下而上）

1. **依赖层 (Dependencies Layer)**
   - `flutter_blue_plus` - 第三方 BLE 库

2. **适配器层 (Adapter Layer)**
   - `FlutterBluePlusAdapter` - 实现 `BleAdapter` 接口
   - 作用：隔离第三方库，便于替换和测试

3. **核心层 (Core Layer)**
   - **连接管理**: `BleStateManager`, `BleDeviceScanner`, `BleDeviceManager`
   - **协议处理**: `AlloopProtocolHandler` - 编解码 Alloop 协议数据帧
   - **命令队列**: `BleCommandQueue` - 智能优先级队列、自动重试、超时处理、中断机制
   - **业务管理**: `SessionManager`, `DeviceStatusManager`, `MeasurementManager`, etc.

4. **API 层 (API Layer)**
   - `AlloopBlue` - SDK 主入口（单例）
   - `AlloopDevice` - 设备实例，封装设备操作

#### 设计原则
- **单一职责原则**: 每个类/模块只负责一个功能领域
- **依赖倒置原则**: 核心层依赖抽象接口（`BleAdapter`），不依赖具体实现
- **适配器模式**: 通过适配器层隔离第三方蓝牙库
- **观察者模式**: 使用 Dart Stream 进行状态和数据通知
- **命令模式**: 使用命令队列管理 BLE 通信

#### 状态管理
- 使用 `Stream` 和 `StreamController` 进行响应式状态管理
- 关键状态流：
  - `bluetoothStateStream` - 蓝牙适配器状态
  - `deviceDiscoveredStream` - 设备发现事件
  - `connectionStateStream` - 设备连接状态
  - 数据通知流（PPG、ACC、测量结果等）

### Testing Strategy

#### 当前状态
- 测试目录已创建但尚未编写测试（计划在阶段3实施）

#### 计划测试策略
1. **单元测试**
   - 协议编解码逻辑（`AlloopProtocolHandler`）
   - 加密算法（SM3 哈希、公钥计算）
   - 命令队列逻辑（重试、超时、FIFO）
   - 工具类（`ByteUtils`, `BleLogger`）

2. **集成测试**
   - 适配器层与 `flutter_blue_plus` 集成
   - 设备连接、授权流程
   - 数据同步完整流程

3. **Mock 测试**
   - 使用 Mock `BleAdapter` 进行核心层测试
   - 隔离 BLE 硬件依赖

4. **测试覆盖率目标**
   - 核心逻辑覆盖率 >80%
   - 协议和加密相关代码覆盖率 100%

### Git Workflow

#### 分支策略
- **主分支**: `main` - 稳定版本，可直接发布
- **开发模式**: 直接在 `main` 分支上提交（小型项目）
- 未来可引入 `develop` 分支用于多人协作

#### Commit 规范
- **格式**: `<type>：<description>`（使用中文冒号）
- **Type 类型**:
  - `feat：` - 新功能
  - `fix：` - Bug 修复
  - `refactor：` - 代码重构
  - `docs：` - 文档更新
  - `test：` - 测试相关
  - `chore：` - 构建/工具配置
- **描述语言**: 使用中文
- **示例**:
  ```
  feat：实现设备授权、添加命令队列
  feat：添加其他核心服务(待实现)
  fix：修复连接超时问题
  ```

#### 发布流程
- 更新 `pubspec.yaml` 版本号
- 更新 `CHANGELOG.md`（计划添加）
- 创建 Git tag（格式：`v1.0.0`）
- 推送到远程仓库

## Domain Context

### Alloop 蓝牙协议核心概念

#### 1. 数据帧格式
所有 BLE 通信使用以下格式：
```
┌──────────┬──────────────┬──────────┐
│ Type     │   Content    │   BCC    │
│ (1字节)  │  (N字节)     │  (1字节) │
└──────────┴──────────────┴──────────┘
```
- **Type**: 帧类型（请求：0x01-0x7F，响应：0x81-0xFF）
- **Content**: 指令内容，长度可变
- **BCC**: 块校验字符，所有字节异或运算结果

#### 2. BLE 服务与特征
- **Ring 主服务**: `8327ad99-2d87-4a22-a8ce-6dd7971c0437`
  - 写特征: `8327ad98-...` - APP 发送命令
  - 通知特征: `8327ad97-...` - 设备推送数据
- **设备信息服务**: `180a`
  - MAC地址: `2a23` (System ID) - 6字节
  - 固件版本: `2a26`
  - 序列号: `2a25`

#### 3. 授权流程（两步认证）

**Step 0: 请求随机密钥 KS**
- APP 发送: `[0x01, 0x00]`
- 设备响应: `[0x81, 0x00, KS(32字节)]`

**Step 1: 验证公钥身份**
- 计算公钥: `publicKey = MAC[5] ^ MAC[4] ^ MAC[3]`
- 计算哈希: `hash = SM3([publicKey, KS])`（使用 SM3 算法）
- APP 发送: `[0x01, 0x01, hash[29], hash[30], hash[31]]`
- 设备响应: `[0x81, 0x01, 0x00, 电量, 步数, 温度...]`

#### 4. 智能优先级命令队列机制
- **5级优先级**: Critical、High、Normal、Low、Background
- **智能中断**: Critical/High 优先级命令可中断低优先级命令（最大延迟500ms）
- **自动重试**: 失败命令自动重试（默认最多3次）
- **差异化超时**: 不同优先级使用不同超时时间（1-10秒）
- **响应匹配**: 根据帧类型自动匹配请求和响应
- **队列统计**: 可选的性能监控和统计功能
- **执行策略**: 支持FIFO、LIFO、分组、轮询等多种同优先级执行策略

#### 5. 设备状态
- 电量、步数、温度、心率、血氧等
- 工作模式：普通模式、测量模式、DFU模式等
- 测量状态：测量中、测量完成、测量失败

## Important Constraints

### 平台差异

#### iOS 限制
- **无法在扫描时获取 MAC 地址**: iOS 系统隐私保护，必须连接后通过 BLE 特征读取
- **解决方案**: 连接后读取 Device Information Service (0x180a) 的 System ID (0x2a23)
- **蓝牙权限**: 必须在 `Info.plist` 声明 `NSBluetoothAlwaysUsageDescription`

#### Android 限制
- **权限复杂性**: Android 12+ 需要 `BLUETOOTH_SCAN` 和 `BLUETOOTH_CONNECT`，Android 12以下需要 `ACCESS_FINE_LOCATION`
- **SDK 自动处理**: SDK 会根据 Android 版本自动请求正确的权限

### 技术约束

1. **授权强制性**: 设备连接后必须先完成授权才能进行其他操作
2. **断线重连**: 设备断开后重新连接，授权状态失效，需重新授权
3. **命令顺序**: 某些命令有依赖关系（如必须先读取设备信息才能配置参数）
4. **数据同步**: 历史数据同步需按时间戳顺序确认，避免数据丢失

### 业务约束

1. **设备兼容性**: 仅支持符合 Alloop 协议的蓝牙设备
2. **协议版本**: 当前支持 Alloop 协议 v1.0
3. **加密算法**: 固定使用 SM3 哈希算法（国密算法）

## External Dependencies

### 第三方库

1. **flutter_blue_plus** (^2.0.2)
   - 用途：底层 BLE 通信
   - 功能：扫描、连接、读写特征、订阅通知
   - 替代方案：可通过适配器层切换到其他 BLE 库

2. **pointycastle** (^4.0.0)
   - 用途：提供 SM3 哈希算法
   - 功能：设备授权时计算 HashedId3
   - 依赖原因：Dart 标准库不包含 SM3 算法

### 系统服务

1. **蓝牙适配器**
   - iOS: Core Bluetooth
   - Android: Bluetooth LE API
   - 依赖：设备必须支持 BLE 4.0+

2. **位置服务**（仅 Android <12）
   - 用途：蓝牙扫描权限依赖位置权限
   - 约束：用户必须授予位置权限才能扫描

### 文档与资源

1. **内部文档**
   - `README.md` - SDK使用、架构设计
   - `docs/Alloop蓝牙协议01.md` - 基础协议规范、应用指令集和授权指令
   - `docs/Alloop蓝牙协议02.md` - 设备状态、事件同步和数据同步指令
   - `docs/Alloop蓝牙协议03.md` - 历史数据同步V2、工厂模式和OTA升级

2. **外部参考**
   - [flutter_blue_plus 文档](https://pub.dev/packages/flutter_blue_plus)
   - [Bluetooth GATT Services](https://www.bluetooth.com/specifications/gatt/services/)
   - [国密 SM3 算法规范](http://www.gmbz.org.cn/)
