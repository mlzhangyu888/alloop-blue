# 功能需求模板

> 使用此模板规划和实施新功能

## 📋 需求信息

### 基本信息
- **功能名称**: _______________
- **需求提出人**: _______________
- **优先级**: 🔴 P0 (必须) / 🟠 P1 (重要) / 🟡 P2 (一般) / 🟢 P3 (可选)
- **预计工期**: _____ 天
- **目标版本**: v_______________

### 功能描述
```
简要描述此功能的目的和价值:
_______________

用户故事:
作为 [角色]，我希望 [功能]，以便 [价值]

使用场景:
1. _______________
2. _______________
3. _______________
```

### 依赖与约束
- **依赖的协议**: _______________（参考 `@docs/Alloop蓝牙协议0X.md`）
- **依赖的功能**: _______________
- **技术约束**: _______________
- **平台要求**: □ iOS / □ Android / □ 通用

---

## 🎯 需求分析

### 阶段 1: 需求澄清

- [ ] **功能边界明确**
  - 包含的功能: _______________
  - 不包含的功能: _______________
  - 与现有功能的关系: _______________

- [ ] **输入输出定义**
  - 输入数据: _______________
  - 输出数据: _______________
  - 数据格式: _______________

- [ ] **性能要求**
  - 响应时间: _______________
  - 吞吐量: _______________
  - 并发要求: _______________

- [ ] **错误处理**
  - 可能的错误场景: _______________
  - 错误提示要求: _______________
  - 容错机制: _______________

### 阶段 2: 技术调研

- [ ] **协议支持调研**
  - 查阅协议文档: `@docs/Alloop蓝牙协议0X.md` § _____
  - 涉及的指令ID: _______________
  - 数据格式要求: _______________

- [ ] **现有代码调研**
  - 类似功能参考: _______________
  - 可复用的模块: _______________
  - 需要修改的模块: _______________

- [ ] **技术方案**
  - 方案选项 1: _______________
    - 优点: _______________
    - 缺点: _______________
  - 方案选项 2: _______________
    - 优点: _______________
    - 缺点: _______________
  - **最终选择**: _______________ （原因: _______________）

---

## 🏗️ 架构设计

### 阶段 3: 架构评审

- [ ] **使用 strategic-planner agent 规划**
  ```markdown
  任务: 规划 [功能名称] 的实现方案

  输出:
  - 模块划分
  - 任务拆解
  - 实施顺序
  - 风险点
  ```

- [ ] **使用 bluetooth-sdk-architect agent 评审**
  ```markdown
  问题:
  - 此功能是否符合分层架构？
  - 应该放在哪一层？
  - 需要创建哪些类？
  - 与现有模块的关系？
  ```

- [ ] **架构设计确认**
  - 新增的类/文件: _______________
  - 修改的类/文件: _______________
  - 依赖关系图:
    ```
    [画出依赖关系]
    ```

### 阶段 4: API 设计

- [ ] **公开 API 设计**
  ```dart
  // 期望的 API 使用方式
  final device = AlloopBlue.instance.getDevice(deviceId);
  await device.connectAndAuthorize();

  // 调用新功能
  final result = await device.newFeature.doSomething();

  // 监听数据（如需要）
  device.newFeature.dataStream.listen((data) {
    print('收到数据: $data');
  });
  ```

- [ ] **API 评审清单**
  - [ ] API 命名清晰易懂
  - [ ] 参数合理，有默认值（如适用）
  - [ ] 返回值类型明确
  - [ ] 异常定义清晰
  - [ ] 使用示例完整

---

## 💻 实施计划

### 阶段 5: 任务拆解

根据复杂度，将功能拆解为可执行的子任务：

**子任务列表:**
- [ ] **任务 1**: _______________ （预计 _____ 小时）
  - 涉及文件: _______________
  - 责任 Agent: _______________

- [ ] **任务 2**: _______________ （预计 _____ 小时）
  - 涉及文件: _______________
  - 责任 Agent: _______________

- [ ] **任务 3**: _______________ （预计 _____ 小时）
  - 涉及文件: _______________
  - 责任 Agent: _______________

### 阶段 6: 具体实施

#### 6.1 数据模型（如需要）

- [ ] **创建数据模型**
  - 文件: `lib/src/models/xxx_model.dart`
  - 字段定义: _______________
  - 工厂方法: `fromBytes()`, `toBytes()`

- [ ] **导出模型**
  - 在 `lib/alloop_blue.dart` 中导出

#### 6.2 协议支持（如需要）

- [ ] **添加协议指令常量**
  - 文件: `lib/src/core/constants/alloop_commands.dart`
  - 指令ID: 0xXX / 0xXX

- [ ] **实现协议编解码**（如需特殊处理）
  - 文件: `lib/src/core/protocol/alloop_protocol_handler.dart`
  - 编码逻辑: _______________
  - 解码逻辑: _______________

#### 6.3 业务逻辑（核心）

- [ ] **创建管理器类**
  - 文件: `lib/src/core/managers/business/xxx_manager.dart`
  - 参考模板: `@.claude/templates/new-business-manager.md`

- [ ] **实现核心方法**
  ```dart
  /// 核心方法 1
  Future<Result> method1() async {
    // 实现逻辑
  }

  /// 核心方法 2
  Stream<Data> get dataStream => _dataController.stream;
  ```

- [ ] **集成到 AlloopDevice**
  - 文件: `lib/src/api/alloop_device.dart`
  - 添加管理器 getter

#### 6.4 错误处理

- [ ] **定义异常类**（如需要新异常）
  - 文件: `lib/src/core/exceptions/alloop_blue_exception.dart`
  - 异常类型: _______________

- [ ] **添加错误处理**
  - try-catch 包装
  - 异常日志记录
  - 友好的错误提示

---

## ✅ 测试验证

### 阶段 7: 单元测试

- [ ] **编写单元测试**
  ```dart
  // test/core/managers/business/xxx_manager_test.dart
  group('XxxManager', () {
    test('should work correctly', () async {
      // 测试逻辑
    });

    test('should handle error', () async {
      // 测试错误处理
    });
  });
  ```

- [ ] **测试覆盖率**
  - 目标覆盖率: ≥ 80%
  - 核心逻辑: 100%

### 阶段 8: 集成测试

- [ ] **真机测试**
  - iOS 测试: □ 通过 / □ 失败
  - Android 测试: □ 通过 / □ 失败

- [ ] **功能验证**
  - [ ] 基本功能正常
  - [ ] 边界情况处理正确
  - [ ] 错误提示友好
  - [ ] 性能符合要求

- [ ] **兼容性测试**
  - [ ] 与现有功能无冲突
  - [ ] 不影响其他模块
  - [ ] API 向后兼容（如适用）

### 阶段 9: 代码审查

- [ ] **使用 code-reviewer agent**
  - 代码质量
  - 安全性
  - 性能
  - 最佳实践

- [ ] **使用 bluetooth-quality-assurance agent**
  - 测试充分性
  - 错误处理
  - 边界情况

---

## 📚 文档完善

### 阶段 10: 文档

- [ ] **代码注释**
  - dartdoc 类注释
  - 方法注释（参数、返回值、异常）
  - 使用示例

- [ ] **更新 README**
  - 在功能特性中添加新功能
  - 添加使用示例
  - 更新开发计划状态

- [ ] **更新快速参考** (`docs/QUICK_REFERENCE.md`)
  - 协议指令速查表（如有新指令）
  - 核心类索引（如有新类）
  - 常见问题（如有）

- [ ] **更新代码导航** (`docs/CODE_MAP.md`)
  - 业务管理器列表
  - 修改场景（如适用）

- [ ] **编写使用示例**
  ```dart
  // 在 example/ 目录或 README 中
  void main() async {
    // 初始化 SDK
    await AlloopBlue.instance.initialize();

    // 使用新功能
    final device = AlloopBlue.instance.getDevice(deviceId);
    await device.connectAndAuthorize();

    // 调用新功能
    final result = await device.newFeature.doSomething();
    print('结果: $result');
  }
  ```

- [ ] **更新 CHANGELOG**（如需要）
  ```markdown
  ## [版本号] - 日期

  ### Added
  - Added [feature name] - [description]
  ```

---

## 🎯 验收标准

### 功能完整性
- [ ] 所有计划的功能都已实现
- [ ] API 使用简洁直观
- [ ] 错误处理完善
- [ ] 文档完整准确

### 质量标准
- [ ] 单元测试通过，覆盖率达标
- [ ] 集成测试通过
- [ ] 代码审查通过
- [ ] 无编译警告和 lint 错误

### 性能标准
- [ ] 响应时间符合要求
- [ ] 内存使用合理
- [ ] 无性能瓶颈

### 兼容性
- [ ] iOS 和 Android 都正常
- [ ] 不影响现有功能
- [ ] 向后兼容（如适用）

---

## 📊 实施总结

### 实施信息
- **开始日期**: _______________
- **完成日期**: _______________
- **实际工期**: _____ 天
- **参与人员**: _______________

### 新增/修改文件列表
```
新增文件:
- lib/src/models/xxx_model.dart
- lib/src/core/managers/business/xxx_manager.dart
- test/core/managers/business/xxx_manager_test.dart

修改文件:
- lib/src/api/alloop_device.dart
- lib/alloop_blue.dart
- docs/QUICK_REFERENCE.md
- docs/CODE_MAP.md
- README.md
```

### 代码统计
- 新增代码: _____ 行
- 修改代码: _____ 行
- 测试代码: _____ 行
- 文档更新: _____ 行

### 遇到的问题和解决方案
```
问题 1: _______________
解决方案: _______________

问题 2: _______________
解决方案: _______________
```

### 经验总结
```
1. _______________
2. _______________
3. _______________
```

---

## 🚀 推荐的 Agent 协作流程

### 大型功能（3天以上）
```
strategic-planner (规划)
    → bluetooth-sdk-architect (架构设计)
    → bluetooth-protocol-handler (协议实现)
    → task-executor (业务实现)
    → code-reviewer (代码审查)
    → bluetooth-quality-assurance (测试)
```

### 中型功能（1-3天）
```
strategic-planner (规划)
    → task-executor (实现)
    → code-reviewer (审查)
```

### 小型功能（<1天）
```
task-executor (直接实现)
    → code-reviewer (快速审查)
```

---

**功能开发愉快！** 🎉
