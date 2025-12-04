import 'package:alloop_blue/alloop_blue.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 用户信息配置卡片
///
/// 支持查询和设置用户信息（性别、年龄、体重、身高）
class UserInfoCard extends StatefulWidget {
  final AlloopDevice device;
  final bool isExecutingCommand;
  final VoidCallback onExecutionStart;
  final void Function(String successMessage) onExecutionEnd;
  final void Function(String errorMessage) onError;

  const UserInfoCard({
    super.key,
    required this.device,
    required this.isExecutingCommand,
    required this.onExecutionStart,
    required this.onExecutionEnd,
    required this.onError,
  });

  @override
  State<UserInfoCard> createState() => _UserInfoCardState();
}

class _UserInfoCardState extends State<UserInfoCard> {
  UserInfo? _currentUserInfo;
  bool _isQuerying = false;
  bool _isEditing = false;

  // 表单控制器
  final _formKey = GlobalKey<FormState>();
  Gender _selectedGender = Gender.male;
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 卡片标题
            Row(
              children: [
                Icon(Icons.person, color: Colors.purple, size: 20),
                const SizedBox(width: 8),
                const Text(
                  '用户信息配置',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '设置用户信息以提高算法精度（性别、年龄、体重、身高）',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // 当前用户信息显示
            if (_currentUserInfo != null && !_isEditing) ...[
              _buildCurrentUserInfo(),
              const SizedBox(height: 16),
            ],

            // 编辑表单
            if (_isEditing) ...[
              _buildUserInfoForm(),
              const SizedBox(height: 16),
            ],

            // 操作按钮
            if (!_isEditing)
              Row(
                children: [
                  // 查询按钮
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.isExecutingCommand || _isQuerying
                          ? null
                          : _handleQueryUserInfo,
                      icon: _isQuerying
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search, size: 18),
                      label: const Text('查询用户信息'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 编辑按钮
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: widget.isExecutingCommand
                          ? null
                          : () => setState(() => _isEditing = true),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('修改用户信息'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  // 取消按钮
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.isExecutingCommand
                          ? null
                          : _handleCancelEdit,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('取消'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 保存按钮
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: widget.isExecutingCommand
                          ? null
                          : _handleSaveUserInfo,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('保存'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// 构建当前用户信息
  Widget _buildCurrentUserInfo() {
    final info = _currentUserInfo!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person, color: Colors.purple, size: 20),
              const SizedBox(width: 8),
              Text(
                '当前用户信息',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow('性别', info.gender.name, Icons.people),
          const SizedBox(height: 6),
          _buildInfoRow('年龄', '${info.age} 岁', Icons.cake),
          const SizedBox(height: 6),
          _buildInfoRow('体重', '${info.weight} kg', Icons.monitor_weight),
          const SizedBox(height: 6),
          _buildInfoRow('身高', '${info.height} cm', Icons.height),
        ],
      ),
    );
  }

  /// 构建信息行
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.purple.shade700),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12,
            color: Colors.purple.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 12, color: Colors.purple.shade900),
        ),
      ],
    );
  }

  /// 构建用户信息表单
  Widget _buildUserInfoForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 性别选择
          Text(
            '性别',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          SegmentedButton<Gender>(
            segments: const [
              ButtonSegment(
                value: Gender.male,
                label: Text('男'),
                icon: Icon(Icons.male),
              ),
              ButtonSegment(
                value: Gender.female,
                label: Text('女'),
                icon: Icon(Icons.female),
              ),
              ButtonSegment(
                value: Gender.other,
                label: Text('其他'),
                icon: Icon(Icons.transgender),
              ),
            ],
            selected: {_selectedGender},
            onSelectionChanged: (Set<Gender> newSelection) {
              setState(() => _selectedGender = newSelection.first);
            },
          ),
          const SizedBox(height: 16),

          // 年龄输入
          TextFormField(
            controller: _ageController,
            decoration: InputDecoration(
              labelText: '年龄（岁）',
              prefixIcon: const Icon(Icons.cake, size: 20),
              border: const OutlineInputBorder(),
              hintText: '例如: 30',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) {
              if (value == null || value.isEmpty) return '请输入年龄';
              final age = int.tryParse(value);
              if (age == null || age < 1 || age > 150) return '年龄范围: 1-150';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // 体重输入
          TextFormField(
            controller: _weightController,
            decoration: InputDecoration(
              labelText: '体重（kg）',
              prefixIcon: const Icon(Icons.monitor_weight, size: 20),
              border: const OutlineInputBorder(),
              hintText: '例如: 70.5',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
            ],
            validator: (value) {
              if (value == null || value.isEmpty) return '请输入体重';
              final weight = double.tryParse(value);
              if (weight == null || weight < 20 || weight > 300) {
                return '体重范围: 20-300 kg';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // 身高输入
          TextFormField(
            controller: _heightController,
            decoration: InputDecoration(
              labelText: '身高（cm）',
              prefixIcon: const Icon(Icons.height, size: 20),
              border: const OutlineInputBorder(),
              hintText: '例如: 175',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) {
              if (value == null || value.isEmpty) return '请输入身高';
              final height = int.tryParse(value);
              if (height == null || height < 50 || height > 250) {
                return '身高范围: 50-250 cm';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  /// 处理查询用户信息
  Future<void> _handleQueryUserInfo() async {
    setState(() => _isQuerying = true);

    try {
      final userInfo = await widget.device.getUserInfo();

      setState(() {
        _currentUserInfo = userInfo;
        _isQuerying = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('用户信息查询成功'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on ParameterNotSetException {
      // 参数未设置（友好提示）
      setState(() => _isQuerying = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Expanded(child: Text('设备尚未绑定用户信息\n请点击"修改用户信息"按钮进行设置')),
              ],
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: '立即设置',
              textColor: Colors.white,
              onPressed: () => setState(() => _isEditing = true),
            ),
          ),
        );
      }
    } on AlloopProtocolException catch (e) {
      // 真正的协议错误
      setState(() => _isQuerying = false);
      widget.onError('查询失败: ${e.message}');
    } catch (e) {
      setState(() => _isQuerying = false);
      widget.onError('查询失败: $e');
    }
  }

  /// 处理保存用户信息
  Future<void> _handleSaveUserInfo() async {
    if (!_formKey.currentState!.validate()) return;

    widget.onExecutionStart();

    try {
      final userInfoRequest = UserInfoRequest(
        gender: _selectedGender,
        age: int.parse(_ageController.text),
        weight: double.parse(_weightController.text),
        height: int.parse(_heightController.text),
      );

      await widget.device.setUserInfo(userInfoRequest);

      // Update the displayed info after setting
      final userInfo = UserInfo(
        gender: userInfoRequest.gender,
        age: userInfoRequest.age,
        weight: userInfoRequest.weight,
        height: userInfoRequest.height,
      );

      setState(() {
        _currentUserInfo = userInfo;
        _isEditing = false;
      });

      widget.onExecutionEnd('用户信息设置成功');
    } on ParameterNotSetException {
      // 设备不允许设置（可能处于工厂模式或其他特殊状态）
      widget.onError('设置失败: 设备当前状态不允许设置用户信息\n请确认设备已正常连接且处于正常工作模式');
    } on AlloopProtocolException catch (e) {
      widget.onError('设置失败: ${e.message}');
    } catch (e) {
      widget.onError('设置失败: $e');
    }
  }

  /// 处理取消编辑
  void _handleCancelEdit() {
    setState(() => _isEditing = false);
    _ageController.clear();
    _weightController.clear();
    _heightController.clear();
  }
}
