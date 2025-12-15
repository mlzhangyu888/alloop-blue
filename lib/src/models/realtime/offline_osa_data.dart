import '../../utils/byte_utils.dart';

/// OSA PPG 单个采样点数据
///
/// 每个 OSA PPG 采样点包含 3 路 PPG 信号（绿光、红光环境光、红外光）
class OsaPpgSample {
  /// 绿光 PPG 信号 (LED_G)
  final int ledG;

  /// 红光环境光 PPG 信号 (LED_Red_Amb)
  final int ledRedAmb;

  /// 红外光 PPG 信号 (LED_IR)
  final int ledIr;

  OsaPpgSample({
    required this.ledG,
    required this.ledRedAmb,
    required this.ledIr,
  });

  @override
  String toString() {
    return 'OsaPpgSample(G=$ledG, RedAmb=$ledRedAmb, IR=$ledIr)';
  }
}

/// OSA 血氧数据点
///
/// 每10个PPG采样点（2秒）产生一个血氧数据
class OsaSpo2Sample {
  /// 血氧饱和度值 (%)
  final int spo2;

  /// 对应的PPG采样点列表（10个点）
  final List<OsaPpgSample> ppgSamples;

  OsaSpo2Sample({
    required this.spo2,
    required this.ppgSamples,
  });

  @override
  String toString() {
    return 'OsaSpo2Sample(spo2=$spo2%, samples=${ppgSamples.length})';
  }
}

/// 离线OSA测量数据模型（协议 0x48）
///
/// 设备主动同步离线的OSA原始数据给APP，属于历史数据同步范畴，
/// 但工作方式类似实时数据同步，且**无需应答**。
///
/// 协议: Alloop 蓝牙协议03 § 7.26
class OfflineOsaData {
  /// 包长度 (n+1)
  final int length;

  /// 剩余PPG条数
  final int restLen;

  /// 本段睡眠数据的起始时间UTC（单位：秒）
  final int startUtc;

  /// 相对时间基准（单位：毫秒）
  ///
  /// 以startUTC为相对时间，当前数据包中PPG离线数据均以此时间戳为基础时间以5HZ的频率进行递增
  final int refUtc;

  /// OSA血氧和PPG数据列表
  final List<OsaSpo2Sample> spo2Data;

  OfflineOsaData({
    required this.length,
    required this.restLen,
    required this.startUtc,
    required this.refUtc,
    required this.spo2Data,
  });

  /// 从协议字节数据解析离线OSA数据
  ///
  /// 协议格式：
  /// ```
  /// | 位置  | 字节数 | 数据元      | 说明                                                 |
  /// |-----|-----|----------|----------------------------------------------------|
  /// | 0   | 1   | ID       | 0x48                                               |
  /// | 1   | 1   | Len      | 包的长度: n+1                                        |
  /// | 2   | 4   | restLen  | 剩余PPG条数                                          |
  /// | 6   | 4   | startUTC | 本段睡眠数据的起始时间UTC（单位：s）                     |
  /// | 10  | 4   | refUTC   | 相对时间基准（单位：ms）                               |
  /// | 14  | 1   | spo2     | 每10个PPG数据,即2s时间产生一个spo2血氧数据                  |
  /// | 15  | 3   | led_G    | 绿光PPG信号                                          |
  /// | 18  | 3   | led_Red_Amb | 红光PPG信号                                      |
  /// | 21  | 3   | led_IR   | 红外PPG信号                                          |
  /// | ... | ... | ...      | 一组OSA数据包含1个血氧值和10个PPG值，每个PPG值有3路PPG信号 |
  /// ```
  ///
  /// 每组OSA数据结构（10个PPG + 1个SPO2）：
  /// ```
  /// | 位置   | 字节数 | 数据       | 说明           |
  /// |------|-----|----------|--------------|
  /// | 0     | 1   | spo2     | 血氧值         |
  /// | 1-3   | 3   | led_G    | PPG1 绿光信号   |
  /// | 4-6   | 3   | led_Red_Amb | PPG1 红光信号  |
  /// | 7-9   | 3   | led_IR   | PPG1 红外信号   |
  /// | 10-12 | 3   | led_G    | PPG2 绿光信号   |
  /// | ...   | ... | ...      | ...（共10组PPG） |
  /// | 91-93 | 3   | led_IR   | PPG10 红外信号  |
  /// ```
  factory OfflineOsaData.fromBytes(List<int> bytes) {
    if (bytes.length < 14) {
      throw ArgumentError(
        'Invalid OSA data length: ${bytes.length} (expected >= 14)',
      );
    }

    // 解析协议头部
    final length = bytes[1];
    final restLen = ByteUtils.getUint32(bytes, 2);
    final startUtc = ByteUtils.getUint32(bytes, 6);
    final refUtc = ByteUtils.getUint32(bytes, 10);

    // 计算数据区域长度
    final dataStart = 14; // ID(1) + Len(1) + restLen(4) + startUTC(4) + refUTC(4)
    final dataBytes = bytes.length - dataStart;

    if (dataBytes == 0) {
      // 没有数据的情况
      return OfflineOsaData(
        length: length,
        restLen: restLen,
        startUtc: startUtc,
        refUtc: refUtc,
        spo2Data: [],
      );
    }

    // 每组OSA数据包含：1个血氧值(1字节) + 10个PPG采样点(每个9字节) = 91字节
    const groupSize = 1 + (10 * 9); // spo2(1) + 10 * PPG(3*3)

    if (dataBytes % groupSize != 0) {
      throw ArgumentError(
        'Invalid OSA data length: data=$dataBytes, not divisible by $groupSize',
      );
    }

    final groupCount = dataBytes ~/ groupSize;
    final spo2Data = <OsaSpo2Sample>[];

    // 解析每组OSA数据
    for (int i = 0; i < groupCount; i++) {
      final groupOffset = dataStart + i * groupSize;

      // 解析血氧值
      final spo2 = bytes[groupOffset + 0];

      // 解析10个PPG采样点
      final ppgSamples = <OsaPpgSample>[];
      for (int j = 0; j < 10; j++) {
        final ppgOffset = groupOffset + 1 + j * 9;

        ppgSamples.add(OsaPpgSample(
          ledG: ByteUtils.getUint24(bytes, ppgOffset + 0),
          ledRedAmb: ByteUtils.getUint24(bytes, ppgOffset + 3),
          ledIr: ByteUtils.getUint24(bytes, ppgOffset + 6),
        ));
      }

      spo2Data.add(OsaSpo2Sample(
        spo2: spo2,
        ppgSamples: ppgSamples,
      ));
    }

    return OfflineOsaData(
      length: length,
      restLen: restLen,
      startUtc: startUtc,
      refUtc: refUtc,
      spo2Data: spo2Data,
    );
  }

  /// 获取总PPG采样点数量
  int get totalPpgSamples => spo2Data.fold(0, (sum, data) => sum + data.ppgSamples.length);

  @override
  String toString() {
    return 'OfflineOsaData('
        'length=$length, restLen=$restLen, '
        'startUtc=$startUtc, refUtc=$refUtc, '
        'groups=${spo2Data.length}, totalPpgSamples=$totalPpgSamples)';
  }
}