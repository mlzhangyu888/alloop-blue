# Alloop蓝牙协议

JY Jiahui Yuan

<table><tr><td>版本</td><td>变更</td><td>日期</td><td>修改人</td></tr><tr><td>V1.0.0</td><td>初稿</td><td>2019</td><td>保持专注且高效</td></tr><tr><td>V1.0.1</td><td></td><td></td><td></td></tr><tr><td></td><td></td><td></td><td></td></tr><tr><td></td><td></td><td></td><td></td></tr></table>

# 1. 范围

本接口规范用来对移动终端APP等与HealthKit通信协议进行定义及说明。

# 2. 术语定义及缩略语

# 2.1 术语定义

略

# 2.2 缩略语

UUID 通用唯一识别码 (Universally Unique Identifier)

BLE蓝牙低功耗（Bluetooth Low Energy）

HK 健康指环 (Health Kit)

IR红外(Infrared Radiation)

Red红光

BCC 异或校验 (Block Check Character)

# 3. 总体要求

HealthKit通过蓝牙功能与移动终端（如手机、PAD等）实现蓝牙无线通信、提供PPG、三轴数据推送等功能，从而在移动终端上实现模式选择、心率、血压监测等应用。

由于功耗要求，确保数据能正常交互的情况下控制每帧的数据长度和发送频率。数据帧结构中去掉常见的LEN字段，双方通过每条命令的固定长度和BCC来验证数据帧是否正常，异常直接过滤处理。

数据模式为大端模式（高位在前）。

# 4. 通信模型

![img.png](Alloop蓝牙协议--通信模型.png) 
APP—HealthKit蓝牙通信模型示意图

手机APP与HealthKit之间的通信模型如图5.1所示。通信模型主要分为两层，分别为蓝牙协议栈、蓝牙应用层。

# 5. 应用交互

# 5.1 蓝牙服务概括

<table><tr><td>Service name</td><td>UUID</td><td>包含特征值</td><td>说明</td></tr><tr><td>Generic Access</td><td>0x1800</td><td></td><td>GAP</td></tr><tr><td>Generic Attribute</td><td>0x1801</td><td></td><td>GATT</td></tr><tr><td>Device Information</td><td>0x180A</td><td>0x2A29 (Manufacturer Name)0x2A25(Serial Number)0x2A26(Firmware Revision)0x2A23(SystemID)0x2A27(Hardware Revision String)</td><td>公共服务，产品信息</td></tr><tr><td>OTA Service</td><td>0xD6EE</td><td>OTA Control: 0x3564(WRITE)</td><td></td></tr><tr><td></td><td></td><td>OTA Data: 0x27F3 (W, WO)</td><td>OTA 相关服务</td></tr><tr><td>Ring Service</td><td>0xCD99</td><td>0xCD98 (Write)
0xCD97 (Notify)</td><td>指环设备服务</td></tr></table>

# 5.2 Device Information Service

<table><tr><td>Names</td><td>UUID</td><td>Properties</td><td>Format</td><td>说明</td></tr><tr><td>Manufacturer Name String</td><td>0x2A29</td><td>Read</td><td>utf8s</td><td>产品型号</td></tr><tr><td>Serial Number String</td><td>0x2A25</td><td>Read</td><td>utf8s</td><td>SN码</td></tr><tr><td>Firmware Revision String</td><td>0x2A26</td><td>Read</td><td>utf8s</td><td>固件版本</td></tr><tr><td>System ID String</td><td>0x2A23</td><td>Read</td><td>utf8s</td><td>MAC地址</td></tr><tr><td>Hardware Revision String</td><td>0x2A27</td><td>Read</td><td></td><td>硬件版本</td></tr></table>

# 5.3 Ring Service

为了实现手机APP通过蓝牙模块与HealthRing进行通信，需要统一蓝牙应用的识别码(UUID)。暂定参考下表：

<table><tr><td>名称</td><td>属性</td><td>UUID值</td><td>说明</td></tr><tr><td>Service UUID</td><td></td><td>8327ad99-2d87-4a22-a8ce-6dd7971c0437</td><td></td></tr><tr><td>Write Characteristic</td><td>Write Without Response</td><td>8327ad98-2d87-4a22-a8ce-6dd7971c0437</td><td>数据下行，APP--&gt;HR</td></tr><tr><td>NotifyCharacteristic</td><td>Notify</td><td>8327ad97-2d87-4a22-a8ce-6dd7971c0437</td><td>数据上行，HR--&gt;HR</td></tr></table>

# 5.4 广播信息

广播信息中需要包含广播名，发现状态为GeneralDiscoverable

# 5.5 数据安全

使用蓝牙协议栈的链路加密功能，加密方式为AES加密；加密的模式是JustWork

# 5.6 蓝牙参数

蓝牙广播间隔位 1000 ms;

連接間隔需要滿足兼容iOS和安卓的要求；

连接参数Fast间隔30ms - 60ms;SlaveLatency:0; Timeout:5s

连接参数Slow：连接间隔390ms-420ms；SlaveLatency: 2；Timeout:5s

# 5.7 蓝牙交互流程

在HealthKit与移动终端APP的通讯基本流程，应符合下图的流程
![img.png](Alloop蓝牙协议--交互流程.png)

# 5.8 指令交互说明

方向说明：上行为HK设备端上传数据给APP端，下行为APP端下发数据给HK设备端。

标注了  $(\star)$  是必须要等待数据应答包的，如果在超时时间内（5S）没有收到应答包，指令需要重发；所有的数据回包指令ID，都是在指令ID的基础上加上0x80，如授权指令0x01的回包指令ID为0x81；交互的指令，不管是上行还是下行，指令最后都要加上BCC异或校验码，长度1个字节。

应用数据帧格式应符合如下规定：

<table><tr><td>Type(1byte)</td><td>Content</td><td>BCC</td></tr></table>

其中：Type：数据类型，1字节，具体定义见 6 应用指令集。

Content: 数据内容，具体定义见 7 应用指令定义相关内容。

BCC校验：从Type到Content。

# 6. 应用指令集

# 6.1 数据请求指令

<table><tr><td>指令功能</td><td>ID</td><td>方向</td><td>功能说明</td></tr><tr><td>*授权指令
(Authorization)</td><td>0x01</td><td>下行</td><td></td></tr><tr><td>*工作模式设置指令
(WorkModeSet)</td><td>0x02</td><td>下行</td><td></td></tr><tr><td>*綁定请求指令
(BindRequest)</td><td>0x03</td><td>下行</td><td></td></tr><tr><td>*参数请求指令
(ParamRequest)</td><td>0x04</td><td>下行</td><td></td></tr><tr><td>*参数设置指令
(ParamSetting)</td><td>0x05</td><td>下行</td><td></td></tr><tr><td>*启动测量指令
(StartMeasureRequest)</td><td>0x06</td><td>下行</td><td></td></tr><tr><td></td><td></td><td></td><td></td></tr><tr><td>*设备状态请求指令
(DeviceStatusRequest)</td><td>0x07</td><td>下行</td><td></td></tr><tr><td>*系統控制指令
(SysContorlRequest)</td><td>0x08</td><td>下行</td><td></td></tr><tr><td>*OTA升級请求指令
(OTAUpdateRequest)</td><td>0x09</td><td>下行</td><td></td></tr><tr><td>*离线OSA数据请求指令
(Deprecated)</td><td>0x0A</td><td>下行</td><td></td></tr></table>

6.2 应用同步指令  

<table><tr><td>指令功能</td><td>ID</td><td>方向</td><td>功能说明</td></tr><tr><td>设备状态同步(DeviceStatusSync)</td><td>0x10</td><td>上行</td><td></td></tr><tr><td>事件状态同步(EventStatusSync)</td><td>0x11</td><td>上行</td><td></td></tr><tr><td>实时PPG数据同步(RT_PPGDataSync)</td><td>0x12</td><td>上行</td><td></td></tr><tr><td>实时加速度数据同步(RT_ACCDataSync)</td><td>0x13</td><td>上行</td><td></td></tr><tr><td>实时测量結果同步(RT.MeasurementsSync)</td><td>0x15</td><td>上行</td><td></td></tr><tr><td>算法验证心率测量同步(VerifyHRSync)</td><td>0x16</td><td>上行</td><td></td></tr><tr><td>算法验证血氧同步(VerifySPO2Sync)</td><td>0x17</td><td>上行</td><td></td></tr><tr><td>历史心率同步(Deprecated)</td><td>0x18</td><td>上行</td><td></td></tr><tr><td>历史血氧同步(Deprecated)</td><td>0x19</td><td>上行</td><td></td></tr><tr><td>定時運動同步(Deprecated)</td><td>0x1B</td><td>上行</td><td></td></tr><tr><td>*历史活动信息同步(Deprecated)</td><td>0x1C</td><td>上行</td><td></td></tr><tr><td></td><td>0x1E</td><td>上行</td><td></td></tr><tr><td>历史测量信息同步(Deprecated)</td><td></td><td></td><td></td></tr><tr><td>*历史测量信息同步(HistoryMeasurementsSync)</td><td>0x40</td><td>上行</td><td></td></tr><tr><td>*历史运动记录同步(HistorySportsRecordSync)</td><td>0x41</td><td>上行</td><td></td></tr><tr><td>实时运动记录同步(RT_SportsRecordSync)</td><td>0x42</td><td>上行</td><td></td></tr><tr><td>*历史活动信息同步(HistoryActivitySync)</td><td>0x43</td><td>上行</td><td></td></tr><tr><td>*历史活动信息同步V2(Deprecated)</td><td>0x44</td><td>上行</td><td>仅适用于只有两个温度传感器的型号</td></tr><tr><td>离线OSA测量数据同步指令(Deprecated)</td><td>0x45</td><td>上行</td><td></td></tr><tr><td>在线OSA测量数据同步指令(Deprecated)</td><td>0x46</td><td>上行</td><td></td></tr><tr><td>*历史活动信息同步V2(HistoryActivitySyncV2)</td><td>0x47</td><td>上行</td><td>仅适用于只有两个温度传感器的型号</td></tr><tr><td>离线OSA测量数据同步指令(OSAoffLineSync)</td><td>0x48</td><td>上行</td><td></td></tr><tr><td>自动运动特征同步指令(AutoSportsFeatureSync)</td><td>0x4A</td><td>上行</td><td></td></tr></table>

# 6.3 工厂模式指令

<table><tr><td>指令功能</td><td>ID</td><td>方向</td><td>功能说明</td></tr><tr><td>退出工厂模式指令</td><td>0x20</td><td>下行</td><td></td></tr><tr><td>进入船运指令</td><td>0x21</td><td>下行</td><td></td></tr><tr><td>PPG 测试指令</td><td>0x22</td><td>下行</td><td></td></tr><tr><td>加速度测试指令</td><td>0x23</td><td>下行</td><td></td></tr><tr><td>LED 测试指令</td><td>0x24</td><td>下行</td><td></td></tr><tr><td>陀螺仪指令 (Deprecated)</td><td>0x25</td><td>下行</td><td></td></tr><tr><td>电量检测指令</td><td>0x26</td><td>下行</td><td></td></tr><tr><td>烧码指令</td><td>0x27</td><td>下行</td><td></td></tr><tr><td>验码指令</td><td>0x28</td><td>下行</td><td></td></tr><tr><td>温度测试指令</td><td>0x29</td><td>下行</td><td></td></tr><tr><td>蓝牙载波测试指令</td><td>0x2A</td><td>下行</td><td></td></tr><tr><td>充放电测试指令</td><td>0x2B</td><td>下行</td><td></td></tr></table>

# 6.4 专项测试指令

<table><tr><td>指令功能</td><td>ID</td><td>方向</td><td>功能说明</td></tr><tr><td>功耗测试请求指令</td><td>0x30</td><td>下行</td><td></td></tr></table>

# 6.5 调试Debug指令

<table><tr><td>指令功能</td><td>ID</td><td>方向</td><td>功能说明</td></tr><tr><td>Debug Trace同步</td><td>0x50</td><td>上行</td><td>同步Debug Trace信息</td></tr><tr><td>DebugTrace请求 (Deprecated)</td><td>0x55</td><td>下行</td><td></td></tr></table>

# 7. 应用指令定义

# 7.1 授权指令

# 描述：

APP与设备通过授权指令交互密钥和加密信息，完成授权的过程。授权过程需要交互两次指令，Step0和Step1。在Step1阶段的应答中，会同步指环的相关设备信息给到APP，方便APP做快速的响应。

# 1. 授权指令

方向：下行，指令ID：0x01

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据內容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x01</td><td></td></tr><tr><td>1</td><td>1</td><td>Step</td><td>0x00: 
Step0,请求KS密钥 
0x01: 
Step1,发送 HashedId3</td><td></td></tr><tr><td>2</td><td>3</td><td>HashedId3</td><td>根据KS值计算的哈希校验值</td><td>Step1時有效</td></tr></table>

# 2. 授权应答

方向：上行，指令ID：0x81

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x81</td><td>授权应答</td></tr><tr><td>1</td><td>1</td><td>Step</td><td>0x00:Step0
0x01:Step1</td><td></td></tr><tr><td>2</td><td>1</td><td>KS/Status</td><td>Step0:KS值，指环生成的随机密钥
Step1:Status
0x00:表示授权成功
其他:授权错误</td><td></td></tr><tr><td>3</td><td>1</td><td>BatteryLevel</td><td>电量等级：0~100%</td><td>Step1时有效</td></tr><tr><td>4</td><td>1</td><td>DeviceState</td><td>设备状态：
0x00:绑定状态(Bind)
0x01:空闲状态(Idle)
0x02:佩戴状态(Wearing)
0x03:测量状态(Measuring)
0x04:在仓状态(Inbox)</td><td>Step1时有效</td></tr><tr><td></td><td></td><td></td><td>0x05:工厂状态(Factory)0x06:运动模式(Sports)0x07:睡眠状态(Sleep)</td><td></td></tr><tr><td>5</td><td>3</td><td>Steps</td><td>当前累计步数</td><td>Step1时有效</td></tr><tr><td>8</td><td>2</td><td>TempA</td><td>温度A</td><td>Step1时有效温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>10</td><td>2</td><td>TempB</td><td>温度B</td><td>Step1时有效温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>12</td><td>2</td><td>TempC</td><td>温度C</td><td>Step1时有效温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>14</td><td>2</td><td>TempD</td><td>温度D</td><td>Step1时有效温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>16</td><td>1</td><td>measureInterval</td><td>0x01:在ECO模式(节能模式)0x00:在标准模式</td><td>Step1时有效</td></tr><tr><td>17</td><td>1</td><td>MonitorStatus</td><td>0x01:处于OSA测量状态</td><td>Step1时有效</td></tr><tr><td>18</td><td>1</td><td>MonitorPla nStatus</td><td>监测计划状态:0x00:监测计划关闭状态0x01:OSA监测中状态0x02:OSA监测待关闭状态其他:无效</td><td>Step1时有效</td></tr><tr><td>19</td><td>2</td><td>Volt</td><td>电池电压(mV)</td><td>Step1时有效</td></tr><tr><td>21</td><td>1</td><td>debugInfo</td><td>测量数据是否包含debug note信息0x00:不包含debug信息0x01:包含debug信息</td><td>Step1时有效</td></tr><tr><td>22</td><td>3</td><td>one_IdacC ode</td><td>数据包含PPG idac_Code信 息</td><td>Step1时有效(1代)</td></tr><tr><td>25</td><td>1</td><td>ringsize</td><td>指环尺寸:6-14</td><td>Step1时有效</td></tr><tr><td>26</td><td>1</td><td>gender</td><td>用户性别:0x01:男</td><td>Step1时有效</td></tr><tr><td></td><td></td><td></td><td>0x02:女
0x03:其他</td><td>如果性别為其他,则固件会默认为男性</td></tr><tr><td>27</td><td>1</td><td>age</td><td>年龄</td><td>Step1时有效</td></tr><tr><td>28</td><td>1</td><td>weight</td><td>体重</td><td>Step1时有效
默认单位为公制kg,其他单位需要转换为kg</td></tr><tr><td>29</td><td>1</td><td>height</td><td>身高</td><td>Step1时有效
默认单位为公制cm,其他单位需要转换为cm</td></tr><tr><td>30</td><td>1</td><td>historyData</td><td>历史数据标志位:
bit0:是否有历史心率血氧
bit1:是否有历史活动数据
bit2:是否有历史运动模式记录
bit3:Trace Debug记录
bit4:是否有离线OSA记录
bit6:是否有运动特征记录</td><td>Step1时有效</td></tr><tr><td>31</td><td>1</td><td>MTU</td><td>指环端的MTU</td><td>Step1时有效
如果MTU低于100或者无法到MTU,
则无法上传测量数据,需要APP端重新设置MTU</td></tr><tr><td>32</td><td>4</td><td>curUTC</td><td>当前的UTC时间戳,基于基础时间2020/1/1 0:0:0</td><td>Step1时有效</td></tr><tr><td>36</td><td>1</td><td>SportsMonitor</td><td>自适应运动检测状态
0x00:运动监测计划关闭状态
0x01:运动监测计划开启状态</td><td></td></tr></table>

```C
/****
授权过程说明
(1)APP请求随机密钥KS
(2)HR 生成随机密钥 KS 后发送给 App
(3)App 根据 HR 的公钥和 KS 做 HASH 运算,然后将 HashedId3 发给 HR
(4)HR 验证 HashedId3 是否正确,正确返回授权成功
****/

示例:

a)假设HealthKit的MAC地址为:84:fd:27:ee:15:00

则公钥为:MAC 地址最后三个字节的异或和,0xee^0x15^0x00 =0xFB

随机密钥KS:0x12

b)HashedId3对应的哈希算法为SM3.

HASH(0xFB||0x12) = 
{
    319cb9b9
    9bbd1939
    b9dfd75e
    baad0760
    139e55b8
    519f8d54
    735e26b7
    94fea011
}

||表示拼接
HasheID3 = 0x319cb9
```

# 7.2 工作模式设置指令

描述：

APP通过下发模式设置指令,选择进入正常工作模式或者工厂模式;同时下发UTC时间和上传设备状态，以节省指令的交互频率

UTC的计时起点时间为2020/1/10:0:0

# 1. 工作模式设置指令

方向：下行，指令ID：0x02

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x02</td><td>1</td></tr><tr><td>1</td><td>1</td><td>Mode</td><td>工作模式
0x00: 正常工作模式
0x01: 绑定模式
0x02: 工厂模式
其他: 无效</td><td>增加绑定模式，是为了在更换用户绑定前，防止数据提前传输</td></tr><tr><td>2</td><td>4</td><td>UTC</td><td>下发当前时间的UTC</td><td></td></tr><tr><td>6</td><td>1</td><td>hb_interval</td><td>蓝牙心跳保活间隔设置</td><td></td></tr><tr><td></td><td></td><td></td><td>心跳间隔=hb_interval*30s</td><td></td></tr><tr><td></td><td></td><td></td><td>0x00:无心跳间隔</td><td></td></tr></table>

# 2. 工作模式设置应答

方向：上行，指令ID：0x82

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x82</td><td></td></tr><tr><td>1</td><td>1</td><td>Mode status</td><td>工作模式设置状态返回: 0x00:正常返回其他:设置失败</td><td></td></tr><tr><td>2</td><td>1</td><td>Sync status</td><td>时间设置状态返回 0x00:正常返回 其他:设置失败</td><td></td></tr></table>

# 7.3 绑定请求指令

描述：

APP 通过绑定请求指令，下发用户绑定信息

# 1. 绑定请求指令

方向：下行，指令ID：0x03

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x03</td><td></td></tr><tr><td>4</td><td>1</td><td>UserID</td><td>用户ID，或者账号ID，用来判断是否为上一个用户</td><td></td></tr><tr><td>5</td><td>1</td><td>Gender</td><td>用户性别:0x01:男0x02:女0x03:其他</td><td>如果性别为其他，则固件会默认为男性</td></tr><tr><td>6</td><td>1</td><td>Age</td><td>用户年龄</td><td></td></tr><tr><td>7</td><td>2</td><td>Weight</td><td>用户体重</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td>单位Kg*10,如体重为62.5Kg,则下发 625 但是固件只精确到Kg</td></tr><tr><td>9</td><td>1</td><td>Height</td><td>用户身高</td><td>单位Cm</td></tr></table>

# 2. 绑定请求应答

方向：上行：指令ID：0x83

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x83</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00:绑定成功
0x01:绑定成功,清除
用户信息
其他:绑定失败</td><td></td></tr></table>

# 7.4 参数请求指令

描述：

APP 通过下发参数请求指令，获取当前设备中的参数信息

# 1. 参数请求指令

方向：下行，指令ID：0x04

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x04</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x01: 预留0x02: 请求IDAC参数0x03: 请求LED的IDAC参数0x04: 请求LED电流0x05: 请求TIA参数0x0A: 请求三轴传感器参数0x10: 请求算法参数0x20: 请求测量间隔参数0x21: 请求用户信息0x22: 请求设置监测计划状态0x23: 请求设置运动监测计划状态其他: 无效</td><td></td></tr></table>

# 2. 参数请求应答（IDAC参数）

方向：上行，指令ID：0x84

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x84</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 3. 参数请求应答（测量间隔参数）

方向：上行，指令ID：0x84

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x84</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x20: 请求测量间隔参数</td><td></td></tr><tr><td>2</td><td>1</td><td>Interval</td><td>测量间隔: 0x00: 正常测量间隔 0x01: 节能模式测量间隔其他: 无效</td><td>正常测量间隔为2.5min心率, 5min血氧节能模式测量间隔为15m</td></tr></table>

# 4. 参数请求应答（用户信息参数）

方向：上行，指令ID：0x84

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x84</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x21: 请求用户信息参数</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 5. 参数请求应答（睡眠监测计划参数）

方向：上行，指令ID：0x84

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x84</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x22:请求监测计划状态</td><td></td></tr><tr><td></td><td></td><td>status</td><td>0x00:OSA监测计划关闭状态0x01:OSA监测中状态0x02:OSA监测待关闭状态</td><td>APP下发了关闭了OSA监测计划指令后，如果指环当前处于睡眠中，则会进入OSA监测待关闭状态！等到指环退出睡眠状态后，就会正式关闭</td></tr></table>

# 6. 参数设置请求应答（自适应运动监测计划参数）

方向：下行，指令ID：0x84

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x84</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x23: 请求运动监测计划状态</td><td></td></tr><tr><td>2</td><td>1</td><td>status</td><td>0x00: 运动监测计划关闭状态0x01: 运动监测计划启动状态</td><td></td></tr></table>

# 7.5 参数设置请求指令

描述：

APP通过下发参数请求指令，获取当前设备中的参数信息

# 1. 参数设置请求指令（IDAC参数）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x02: 设置 IDAC 参数</td><td></td></tr><tr><td>2</td><td>1</td><td>Pol</td><td>0: +1: - (默认)</td><td></td></tr><tr><td>3</td><td>1</td><td>IDAC_Rang</td><td>0: ±15.875 μA1: ±31.75 μA (默认)2: ±63.5 μA3: ±127 μA</td><td></td></tr><tr><td>4</td><td>1</td><td>SW</td><td>0: enable
1: disable</td><td></td></tr></table>

# 2. 参数设置请求指令（IDAC偏置）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x03: 设置 LED 的 IDAC 偏置</td><td></td></tr><tr><td>2</td><td>1</td><td>IDAC_Led1</td><td>0~127</td><td>IDAC_Rang:0 (unit of 0.125 uA) // ±127*0.125=±15.875uA
IDAC_Rang:1 (unit of 0.25uA) (默认)
IDAC_Rang:2 (unit of 0.5 uA)
IDAC_Rang:3 (unit of 1 uA)</td></tr><tr><td>3</td><td>1</td><td>IDAC_Led2</td><td>0~127</td><td>同上</td></tr><tr><td>4</td><td>1</td><td>IDAC_Led3</td><td>0~127</td><td>同上</td></tr><tr><td>5</td><td>1</td><td>IDAC_Led4</td><td>0~127</td><td>同上</td></tr></table>

# 3. 参数设置请求指令（LED电流）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x04: 设置LED 的电流</td><td></td></tr><tr><td>2</td><td>1</td><td>Cur_Led1</td><td>0~250</td><td>单位0.2mA</td></tr><tr><td>3</td><td>1</td><td>Cur_Led2</td><td>0~250</td><td>同上</td></tr><tr><td>4</td><td>1</td><td>Cur_Led3</td><td>0~250</td><td>同上</td></tr><tr><td>5</td><td>1</td><td>Cur_Led4</td><td>0~250</td><td>同上</td></tr></table>

# 4. 参数设置请求指令（TIA参数）

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x05: 设置TIA参数</td><td></td></tr><tr><td>2</td><td>1</td><td>Channel</td><td>0: 设置 led1、led4 TIA1: 设置 led2、led3 TIA</td><td></td></tr><tr><td>3</td><td>1</td><td>RF</td><td>0:500K1:250K2:100K3:50K4:25K5:10K6:1M7:2M8:1.5M</td><td></td></tr><tr><td>4</td><td>1</td><td>Cf</td><td>0:5p1:2.5p2:10p3:7.5p4:20p5:17.5p6:25p7:22.5p</td><td></td></tr></table>

# 5. 参数设置请求指令（测量间隔）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x20: 设置测量间隔参数</td><td></td></tr><tr><td>2</td><td>1</td><td>Interval</td><td>测量间隔: 0x00: 正常测量间隔 0x01: 节能模式测量间隔 其他: 无效</td><td>正常测量间隔为2.5min心率, 5min血氧 节能模式测量间隔为15min心率, 30min血氧</td></tr></table>

# 6. 参数设置请求指令（用户信息参数）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x21: 设置用户信息参数</td><td></td></tr><tr><td>2</td><td>1</td><td>Gender</td><td>用户性别: 0x01: 男 0x02: 女 0x03: 其他</td><td>如果性别为其他,则固件会默认为男性</td></tr><tr><td>3</td><td>1</td><td>Age</td><td>年龄</td><td></td></tr><tr><td>4</td><td>2</td><td>Weight</td><td>用户体重</td><td>单位KG,如体重为62.5KG,则下发625</td></tr><tr><td>6</td><td>1</td><td>Height</td><td>用户身高</td><td>单位cm</td></tr></table>

# 7. 参数设置请求指令（监测计划参数）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x22: 设置监测计划状态</td><td></td></tr><tr><td>2</td><td>1</td><td>status</td><td>0x00: 关闭OSA监测计划0x01: 启动OSA监测计划0x02: 立即关闭OSA监测计划</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 8. 参数设置请求指令（自适应运动监测计划参数）

方向：下行，指令ID：0x05

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x05</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>0x23: 设置运动监测计划状态</td><td></td></tr><tr><td>2</td><td>1</td><td>status</td><td>0x00: 关闭运动监测计划0x01: 启动运动监测计划</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 9. 参数请求指令

方向：上行，指令ID：0x85

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x85</td><td></td></tr><tr><td>1</td><td>1</td><td>Type</td><td>设置项</td><td></td></tr><tr><td>2</td><td>1</td><td>Status</td><td>0x00: 设置成功
其他: 设置失败</td><td></td></tr></table>

# 7.6 启动测量请求

描述：APP下发启动测量请求指令，控制设备进入不同的测量模式

# 1. 启动测量请求指令

方向：下行，指令ID：0x06

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x06</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00:停止测量0x01:启动实时心率测量0x02:启动实时血氧测量0x03:启动运动模式测量0x04:启动OSAS监测模式(Deprecated)(以下模式工厂模式下生效)0x10:启动工厂心率验证测量0x11:启动血氧算法验证测量0x12:启动心率算法验证测量0x13:启动工厂血氧免心率验证测量0x14:启动OSA验证测量</td><td>(1)实时测量为点测模式(2)算法验证测量会实时上传PPG和三轴数据以及实时测量结果,仅工厂模式下有效(3)如果当前处在运动模式下,则点测不生效(4)运动模式下,停止测量会退出运动模式(5)蓝牙断开后会自动停止点测模式和OSAS测量</td></tr><tr><td>2</td><td>1</td><td>type</td><td>心率算法验证测量0x00:正常睡眠0x01:户外跑步0x02:户外步行0x03:室内跑步0x04:户外骑行</td><td></td></tr><tr><td>2</td><td>1</td><td>type</td><td>运动模式SportMode0x01:户外跑步0x02:户外步行0x03:室内跑步0x04:户外骑行0x05:室内动感单车</td><td>运动模式下有效</td></tr><tr><td>3</td><td>1</td><td>timeout</td><td>运动模式断连超时时间30min为单位间隔设置范围:1~16,如16*30min=8h</td><td>运动模式下有效不在设备范围内则使用设备默认超时时间</td></tr><tr><td>2</td><td>4</td><td>osaSn/startUTC</td><td>OSA测量序列号/起始UTC时间戳4个字节的流水序列号,用于区分是否是当次的OSA测量,同时也是本次OSA测量的起始时间戳,用于计算OSA原始数据的相对每帧的时间戳(Deprecated)</td><td>OSA检测模式下有效</td></tr><tr><td>6</td><td>4</td><td>CurRefUTC</td><td>OSA测量当前时间戳(Deprecated)</td><td>OSA检测模式下有效</td></tr></table>

# 2. 启动测量请求应答

方向：上行，指令ID：0x86

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x86</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回0xFC: 运动模式启动失败,已经处于运动模式中0xFD: 运动模式启动失败,历史数据未上传完成0xFE: 指环在仓其他: 无效</td><td></td></tr></table>

# 7.7 设备状态请求

描述：

# 1. 设备状态请求指令

方向：下行，指令ID：0x07

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x07</td><td></td></tr><tr><td>1</td><td>1</td><td>Request</td><td>0x00: 请求设备状态
其他: 无效</td><td></td></tr></table>

# 2. 设备状态请求应答

方向：上行，指令ID：0x87

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x87</td><td></td></tr><tr><td>1</td><td>1</td><td>BatteryLevel</td><td>电池电量0%~100%</td><td></td></tr><tr><td>2</td><td>1</td><td>DeviceState</td><td>设备状态
0x00:绑定状态(Bind)
0x01:空闲状态(Idle)
0x02:佩戴状态(Wearing)
0x03:测量状态(Measuring)
0x04:在仓状态(Shopping)
0x05:工厂状态(Factory)
0x06:运动模式状态(Sports)
0x07:睡眠状态(Sleep)</td><td></td></tr><tr><td>3</td><td>3</td><td>Steps</td><td>当前步数</td><td></td></tr><tr><td>6</td><td>2</td><td>TempA</td><td>温度A</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>8</td><td>2</td><td>TempB</td><td>温度B</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>10</td><td>2</td><td>TempC</td><td>温度C</td><td>温度范围:-30°C~70°C,单位(0.1°C)
RCA01项目中此字段为0</td></tr><tr><td>12</td><td>2</td><td>TempD</td><td>温度D</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td>温度范围: -30°C~70°C,单位(0.1°C)RCA01项目中此字段为0</td></tr><tr><td>14</td><td>2</td><td>Volt</td><td>电池电压</td><td>单位mV</td></tr><tr><td>16</td><td>1</td><td>HistoryData</td><td>历史数据标志位:bit0:是否有历史心率血氧bit1:是否有历史活动数据bit2:是否有历史运动模式记录bit3:TraceDebug记录bit4:是否有离线OSA记录bit6:是否有运动特征记录</td><td></td></tr><tr><td>17</td><td>1</td><td>ChargerStatus</td><td>充电仓状态bit[0:6]:充电仓电量1~100%bit7:充电仓充电状态0:非充电状态1:充电状态</td><td>指环处于在仓状态有效0xFF则表示非充电仓设备充电</td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.8 系统控制指令

描述：

APP下发控制指令

1. 系统控制请求指令

方向：下行，指令ID：0x08

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x08</td><td></td></tr><tr><td>1</td><td>1</td><td>Control</td><td>0x00: 无效0x01: 控制指环链路断开(Deprecated)0x02: 控制指环系统重启0x03: 控制指环回复出厂状态0x04: 控制指环进入飞行模式其他: 无效</td><td></td></tr></table>

# 2. 系统控制请求应答

方向：上行，指令ID：0x88

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x88</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00:正常返回其他:无效</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.9 OTA 升级请求

描述：

APP下发进入OTA的请求指令

1. OTA升级请求指令

方向：下行，指令ID：0x09

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x09</td><td></td></tr><tr><td>1</td><td>6</td><td>Verify</td><td>校验码: 
MAC XOR &quot;ALTECH&quot;</td><td>如MAC为1C:34:F1:EE:BC:1C, 
ALTECH的ASCII为 
4A,5A,54,45,43,48 
则异或后的结果为: 
0x56 0x6E 0xA5 0xAB 0xFF 0x54</td></tr></table>

# 2. OTA升级请求应答

方向：上行，指令ID：0x89

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x89</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
0x01: 校验失败</td><td></td></tr></table>

# 7.10 设备状态同步

描述：

设备主动上传同步设备状态给APP

# 1. 设备状态同步指令

方向：上行，指令ID：0x10

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x10</td><td></td></tr><tr><td>1</td><td>1</td><td>BatteryLevel</td><td>电池电量0%~100%</td><td></td></tr><tr><td>2</td><td>1</td><td>DeviceState</td><td>设备状态0x00:绑定状态(Bind)0x01:空闲状态(Idle)0x02:佩戴状态(Wearing)0x03:测量状态(Measuring)0x04:在仓状态(Inbox)0x05:工厂状态(Factory)0x06:运动模式状态(Sports)0x07:睡眠状态(Sleep)</td><td></td></tr><tr><td>3</td><td>3</td><td>Steps</td><td>当前步数</td><td></td></tr><tr><td>6</td><td>2</td><td>TempA</td><td>温度A</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>8</td><td>2</td><td>TempB</td><td>温度B</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>10</td><td>2</td><td>TempC</td><td>温度C</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>12</td><td>2</td><td>TempD</td><td>温度D</td><td>温度范围:-30°C~70°C,单位(0.1°C)</td></tr><tr><td>14</td><td>2</td><td>Volt</td><td>电池电压</td><td>单位(mV)</td></tr><tr><td>16</td><td>1</td><td>HistoryData</td><td>历史数据标志位:bit0:是否有历史心率血氧</td><td></td></tr><tr><td></td><td></td><td></td><td>bit1:是否有历史活动数据
bit2:是否有历史运动模式记录
bit3:TraceDebug记录
bit4:是否有离线OSA记录
bit6:是否有运动特征记录</td><td></td></tr><tr><td>17</td><td>1</td><td>ChargerStatus</td><td>充电仓状态
bit[0:6]:充电仓电量:1~100%
bit7:充电仓充电状态
0:非充电状态
1:充电状态</td><td>指环处于在仓状态有效
0xFF则表示非充电仓设备充电</td></tr></table>

# 2. 设备状态同步应答

方向：下行，指令ID：0x90

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x90</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 无效</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.11 事件状态同步

描述：

设备主动上传同步设备产生的事件给APP

# 1. 事件状态同步指令

方向：上行，指令ID：0x11

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x11</td><td></td></tr><tr><td>1</td><td>1</td><td>errcode</td><td>错误（警告）事件：
0x00:无错误状态
充电相关错误：
0x01:充电温度过高(&gt;42℃)，暂停充电
0x02:充电温度过低(&lt;0℃)，暂停充电</td><td>从0x10电池故障开始的错误，都是无法恢复的硬件故障，需要退换</td></tr><tr><td></td><td></td><td></td><td>0x03:充电温度很低(0°C~10°C),慢速充电0x04:充电温度较低(10°C~18°C),慢速充电0x05:充电接触不良,暂停充电0x06:充电过放,涓流充电0x07:充电温度过低,保持保护,暂停充电硬件故障:0x10:电池故障0x11:通讯总线故障0x12:加速度传感器故障0x13:PPG传感器故障0x14:电源管理故障0x15:温度传感器故障其他:0x20:OTA升级超时事件0x21:OTA升级校验失败事件0x22:OTA升级写入失败事件</td><td></td></tr><tr><td>2</td><td>1</td><td>events</td><td>0x00:无事件运动事件:0x01:久坐提醒事件0x02:久坐解除事件电量通知事件:0x11:充电完成事件0x12:电量不足(10%-20%)事件0x13:电量不足(5%-10%)事件0x14:电量不足(0%-5%)事件OSA错误:0x20:OSA低电量导致无法启动错误码0x21:OSA存储已满导致无法启动错误码</td><td></td></tr><tr><td>3</td><td>1</td><td>powerLevel</td><td>当前电量等级</td><td></td></tr></table>

# 2. 事件状态同步应答

方向：下行，指令ID：0x91

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x91</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 无效</td><td></td></tr></table>

# 7.12 实时PPG数据同步

描述：

设备主动上传同步PPG实时采集数据给APP

# 1. PPG实时数据同步指令

方向：上行，指令ID：0x12

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td><td></td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x12</td><td></td><td></td></tr><tr><td>1</td><td>2</td><td>PackCount</td><td>数据包 count (持续递增)</td><td></td><td></td></tr><tr><td>3</td><td>1</td><td>Frame Total</td><td>每个数据包的总帧数</td><td></td><td></td></tr><tr><td>4</td><td>1</td><td>Frame Seq</td><td>当前帧的序号</td><td></td><td></td></tr><tr><td>5</td><td>1</td><td>Len</td><td>包的长度: n+1</td><td></td><td></td></tr><tr><td>6</td><td>3</td><td>led_G</td><td>绿光PPG信号</td><td></td><td></td></tr><tr><td>9</td><td>3</td><td>led_G_Amb</td><td>绿光PPG信号</td><td></td><td></td></tr><tr><td>12</td><td>3</td><td>led_red_Amb</td><td>红光PPG信号</td><td></td><td></td></tr><tr><td>15</td><td>3</td><td>led_IR</td><td>红外PPG信号</td><td></td><td></td></tr><tr><td></td><td></td><td></td><td>......</td><td>[6]:[15]</td><td></td></tr><tr><td></td><td>1</td><td>led_G_IDAC</td><td></td><td></td><td></td></tr><tr><td></td><td>1</td><td>led_G_Amb_IDAC</td><td></td><td></td><td></td></tr><tr><td></td><td>1</td><td>ledRed_AmbIDAC</td><td></td><td></td><td></td></tr><tr><td></td><td>1</td><td>led_IR_IDAC</td><td></td><td></td><td></td></tr><tr><td></td><td>3</td><td>Capture_Time</td><td>时间戳序号</td><td></td><td></td></tr><tr><td></td><td>1</td><td>rF</td><td>高4位:led_G、led_G_Amb低4位:led Red_Amb、led_IR</td><td></td><td></td></tr></table>

5:10K(one_IdacCode/100),

2:100K(one_IdacCode/10),

6:1M

# 2. PPG实时数据同步应答

方向：下行，指令ID：0x92

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x92</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCou nt</td><td>0x00:数据接受正确且完整，无需重传，FrameState帧状态数据不会下发0x01:数据包接收有误，需要重传</td><td></td></tr><tr><td>3</td><td>1</td><td>Status</td><td>[bit0]-[bit31]分别对于第0帧~第31帧的数据接收状态0表示接收成功；1表示接收失败</td><td></td></tr><tr><td>4</td><td>4</td><td>FrameSt ate</td><td>...FrameState随着数据包的总帧数可拓展</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.13 实时ACC数据同步

描述：

设备主动上传同步ACC实时采集数据给APP

# 1. ACC实时数据同步指令

方向：上行，指令ID：0x13

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x13</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCount</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Frame Total</td><td>每个数据包的总帧数</td><td></td></tr><tr><td>4</td><td>1</td><td>Frame Seq</td><td>当前帧的序号</td><td></td></tr><tr><td>5</td><td>1</td><td>Len</td><td>包的长度: n+1</td><td></td></tr><tr><td>6</td><td>2</td><td>Accel_X</td><td>X轴信号</td><td>有符号型</td></tr><tr><td>8</td><td>2</td><td>Accel_Y</td><td>Y轴信号</td><td>有符号型</td></tr><tr><td>10</td><td>2</td><td>Accel_Z</td><td>Z轴信号</td><td>有符号型</td></tr><tr><td>...</td><td>...</td><td>...</td><td>......</td><td>[6]:[10]</td></tr><tr><td></td><td>3</td><td>Capture_Time</td><td>时间戳序号</td><td></td></tr></table>

# 2. ACC实时数据同步应答

方向：下行，指令ID：0x93

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x93</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCou nt</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Status</td><td>0x00:数据接受正确且完整,无需重传,FrameState帧状态数据不会下发0x01:数据包接收有误,需要重传</td><td></td></tr><tr><td>4</td><td>4</td><td>FrameSta te</td><td>[bit0]-[bit31]分别对于第0帧~第31帧的数据接收状态0表示接收成功;1表示接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td>...FrameState 随着数据包的总帧数可拓展</td><td></td></tr></table>

# 7.14 实时Gyro数据

描述：

设备主动上传同步Gyro实时采集数据给APP

1. Gyro实时数据同步指令

方向：上行，指令ID：0x14

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x14</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCount</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Frame Total</td><td>每个数据包的总帧数</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr><tr><td>4</td><td>1</td><td>Frame Seq</td><td>当前帧的序号</td><td></td></tr><tr><td>5</td><td>1</td><td>Len</td><td>包的长度: n+1</td><td></td></tr><tr><td>6</td><td>2</td><td>Gyro_X</td><td>X轴信号</td><td>有符号型</td></tr><tr><td>8</td><td>2</td><td>Gyro_Y</td><td>Y轴信号</td><td>有符号型</td></tr><tr><td>10</td><td>2</td><td>Gyro_Z</td><td>Z轴信号</td><td>有符号型</td></tr><tr><td>...</td><td>...</td><td>...</td><td>......</td><td>[6]:[10]</td></tr><tr><td></td><td>3</td><td>Capture_Time</td><td>时间戳序号</td><td></td></tr></table>

# 2. Gyro实时数据同步应答

方向：下行，指令ID：0x94

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x94</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCou nt</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Status</td><td>0x00:数据接受正确且完整,无需重传,FrameState帧状态数据不会下发0x01:数据包接收有误,需要重传</td><td></td></tr><tr><td>4</td><td>4</td><td>FrameSta te</td><td>[bit0]-[bit31]分别对于第0帧~第31帧的数据接收状态0表示接收成功;1表示接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td>...FrameState 随着数据包的总帧数可拓展</td><td></td></tr></table>

# 7.15 实时四元数数据同步

描述：

设备主动上传同步四元数实时采集数据给APP

# 1. 四元数实时数据同步指令

方向：上行，指令ID：0x18

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x18</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCount</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Frame Total</td><td>每个数据包的总帧数</td><td></td></tr><tr><td>4</td><td>1</td><td>Frame Seq</td><td>当前帧的序号</td><td></td></tr><tr><td>5</td><td>1</td><td>Len</td><td>包的长度: n+1</td><td></td></tr><tr><td>6</td><td>4</td><td>SFLP_X</td><td>X分量</td><td>有符号型</td></tr><tr><td>10</td><td>4</td><td>SFLP_Y</td><td>Y分量</td><td>有符号型</td></tr><tr><td>14</td><td>4</td><td>SFLP_Z</td><td>Z分量</td><td>有符号型</td></tr><tr><td>18</td><td>4</td><td>SFLP_W</td><td>W分量</td><td>有符号型</td></tr><tr><td>...</td><td>...</td><td>...</td><td>......</td><td>[6]:[18]</td></tr><tr><td></td><td>3</td><td>Capture_Time</td><td>时间戳序号</td><td></td></tr></table>

# 2. 四元数实时数据同步应答

方向：下行，指令ID：0x98

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x98</td><td></td></tr><tr><td>1</td><td>2</td><td>PackCou nt</td><td>数据包 count</td><td></td></tr><tr><td>3</td><td>1</td><td>Status</td><td>0x00:数据接受正确且完整，无需重传，FrameState帧状态数据不会下发0x01:数据包接收有误，需要重传</td><td></td></tr><tr><td>4</td><td>4</td><td>FrameSta te</td><td>[bit0]-[bit31]分别对于第0帧~第31帧的数据接收状态0表示接收成功；1表示接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td>...FrameState 随着数据包的总帧数可拓展</td><td></td></tr></table>

# 7.16 实时测量结果同步

描述：

点测实时测量数据结果同步

1. 实时测量结果同步指令

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据內容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x15</td><td></td></tr><tr><td>1</td><td>1</td><td>type</td><td>测量结果类型0x00:hr0x01:spo20x10:算法驗證實時hr0x11:算法驗證實時spo2</td><td>算法验证实时数据为工厂模式下验证算法使用,与正常模式下的实时测量结果数据格式有差异</td></tr><tr><td>2</td><td>1</td><td>hr</td><td>心率值</td><td>type为hr或算法验证hr时有效</td></tr><tr><td>3</td><td>1</td><td>item2p5</td><td>每2.5分钟活动类型</td><td>type为hr或算法验证hr时有效</td></tr><tr><td>4</td><td>1</td><td>info</td><td>bit0:测量結果0:测量成功1:测量失败bit1:信号来源0:绿光1:红光红外bit3:时间同步标志位0:时间已同步1:时间未同步bit4~bit7:conf置信度</td><td>type为hr或算法验证hr时有效</td></tr><tr><td>5</td><td>4</td><td>hrv_vlf</td><td>小端低位在前,float型</td><td></td></tr><tr><td>9</td><td>4</td><td>hrv_lf</td><td>小端</td><td></td></tr><tr><td>13</td><td>4</td><td>hrv_hf</td><td>小端</td><td>HRV高频分量</td></tr><tr><td>17</td><td>4</td><td>hrv_rr1</td><td>小端</td><td>HRV RR间期1</td></tr><tr><td>21</td><td>4</td><td>hrv_rr2</td><td>小端</td><td>HRV RR间期2</td></tr><tr><td>25</td><td>1</td><td>hz8(hr_c onf</td><td>uint8_t</td><td>8Hz心率置信度</td></tr><tr><td>26</td><td>1</td><td>hz8(hr)</td><td>uint8_t</td><td>8Hz心率值</td></tr><tr><td>27</td><td>1</td><td>hz8_acc_ hr</td><td>uint8_t</td><td>8Hz加速度计辅助心率</td></tr><tr><td>2</td><td>4</td><td>ac_ir</td><td>红外交流分量</td><td>type为spo2或算法验证spo2时有效</td></tr><tr><td>6</td><td>2</td><td>pi_IR</td><td>红外AC/DC</td><td>type为spo2或算法验证spo2时有效</td></tr><tr><td>8</td><td>4</td><td>ac_rl</td><td>紅光交流分量</td><td>type为spo2或算法验证spo2时有效</td></tr><tr><td>12</td><td>2</td><td>pi_rl</td><td>紅光AC/DC</td><td>type为spo2或算法验证spo2时有效</td></tr><tr><td>14</td><td>1</td><td>spo2</td><td>血氧值</td><td>type为spo2或算法验证spo2时有效</td></tr><tr><td>15</td><td>1</td><td>info</td><td>信息
bit0: 测量结果
0: 测量成功
1: 测量失败</td><td>type为spo2或算法验证spo2时有效</td></tr></table>

# 2. 实时测量结果同步应答

方向：下行，指令ID：0x95

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x95</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.17 算法验证心率测量同步

描述：

目前主要用于工厂模式下算法验证数据上传

1. 算法验证心率测量同步指令

方向：上行，指令ID：0x16

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x16</td><td></td></tr><tr><td>1</td><td>4</td><td>UTC</td><td>时间戳</td><td></td></tr><tr><td>5</td><td>1</td><td>hr</td><td>心率值</td><td></td></tr><tr><td>6</td><td>2</td><td>hrv</td><td>心率变异性</td><td></td></tr><tr><td>8</td><td>1</td><td>resprate</td><td>呼吸率</td><td></td></tr><tr><td>9</td><td>2</td><td>acti_count</td><td>加速度当量</td><td></td></tr><tr><td>11</td><td>1</td><td>item2p5</td><td>每2.5分钟活动类型</td><td></td></tr><tr><td>12</td><td>1</td><td>info</td><td>bit0: 测量結果
0: 测量成功
1: 测量失败
bit1: 信号来源
0: 绿光
1: 红光红外
bit4~bit7:
conf置信度</td><td></td></tr><tr><td>13</td><td>1</td><td>mov_class</td><td>活动类型</td><td></td></tr><tr><td>14</td><td>20</td><td>note</td><td>note信息</td><td>DebugInfo
字段為1時有效</td></tr></table>

# 2. 算法验证心率测量同步应答

方向：下行，指令ID：0x96

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x96</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.18 算法验证血氧测量同步

描述：

目前主要用于工厂模式下算法验证数据上传

1. 算法验证血氧测量同步指令

方向：上行，指令ID：0x17

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据內容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x17</td><td></td></tr><tr><td>1</td><td>4</td><td>UTC</td><td>時間戳</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr><tr><td>5</td><td>1</td><td>spo2</td><td>血氧值</td><td></td></tr><tr><td>6</td><td>1</td><td>info</td><td>bit0: 測量結果
0: 測量成功
1: 測量失敗
bit3: 时间同步标志位
0: 时间已同步
1: 时间未同步</td><td></td></tr></table>

# 2. 算法验证血氧气测量同步应答

方向：下行，指令ID：0x97

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x97</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.19 历史测量信息同步

描述：

上传存储在设备中的历史心率血氧测量数据

1. 历史测量信息同步指令

方向：上行，指令ID：0x40

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x40</td><td></td></tr><tr><td>1</td><td>2</td><td>restAmount</td><td>除本数据帧的记录组数，剩余的记录组数</td><td></td></tr><tr><td>3</td><td>4</td><td>UTC</td><td>時間戳</td><td></td></tr><tr><td>7</td><td>1</td><td>hr</td><td>心率值</td><td>有效范围：30~199
低于30的值为标识码</td></tr><tr><td>8</td><td>1</td><td>hrv</td><td>心率变异性</td><td></td></tr><tr><td>9</td><td>1</td><td>conf</td><td>心率值置信度</td><td></td></tr><tr><td>10</td><td>1</td><td>resprate</td><td>呼吸率</td><td>有效範圍: 1~30</td></tr><tr><td>11</td><td>1</td><td>spo2</td><td>血氧飽和度</td><td></td></tr><tr><td>12</td><td>1</td><td>item2p5</td><td>每2.5分钟活动类型</td><td></td></tr><tr><td>13</td><td>7.5</td><td>acti_count[5]</td><td>活动当量5个,每个活动当量占用1.5个字节</td><td>解析可参考如下:如数据序列:{0x01,0x12,0x34,0x56,0x78,0x9A,0xBC,0xCD};acti_count[0] = 0x011;acti_count[1] = 0x234;acti_count[2] = 0x567;acti_count[3] =0x89A;acti_count[4] = 0xBCD;最後半個字節0xE為info字段</td></tr><tr><td>20</td><td>0.5</td><td>info</td><td>测量信息</td><td>bit0:HR测量结果0:测量成功1:测量失败bit1:SPO2测量结果0:测量成功1:测量失败bit2:测量源0:绿光1:红光红外bit3:测量类型0:普通日常类型1:运动日常类型</td></tr><tr><td></td><td></td><td></td><td></td><td>当测量类型为运动日常类型时,bit[0:2]表示了运动的类型autoSportType,只有3个bit,最多表示7种运动类型;解析方式如下:0x00:无,需要评估下数据库字段0x00表示普通日常数据;0x01:自动健走0x02:自动跑步0x03:自动户外骑行0x04:球类运动</td></tr><tr><td></td><td></td><td></td><td></td><td>其他:待定
当测量心率类型为运动日常时,HR测量结果、SPO2测量结果以及测量源均默认为0</td></tr><tr><td></td><td></td><td>。。。。</td><td>[3]:[20]</td><td></td></tr></table>

# 2. 历史测量信息同步应答

方向：下行，指令ID：0xC0

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC0</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.20 历史运动记录同步

描述：

上传存储在设备中的历史运动模式记录信息

# 1. 历史运动记录同步指令

方向：上行，指令ID：0x41

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x41</td><td></td></tr><tr><td>1</td><td>2</td><td>restAmount</td><td>除本数据帧的记录组 数，剩余的记录组数</td><td></td></tr><tr><td>3</td><td>4</td><td>utc</td><td>時間戳</td><td></td></tr><tr><td>7</td><td>1</td><td>hr</td><td>心率</td><td></td></tr><tr><td>8</td><td>1</td><td>steps</td><td>步数</td><td></td></tr><tr><td>9</td><td>2</td><td>acti_count</td><td>活动当量</td><td></td></tr><tr><td>11</td><td>1</td><td>conf</td><td>心率值置信度</td><td></td></tr><tr><td>12</td><td>1</td><td>info</td><td>测量信息：</td><td></td></tr><tr><td></td><td></td><td></td><td>bit0:type电流
0: PPG心率
1: ACC心率</td><td></td></tr><tr><td></td><td></td><td>。。。。</td><td>[3]:[12]</td><td></td></tr></table>

# 2. 历史运动记录同步应答

方向：下行，指令ID：0xC1

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC1</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.21 实时运动记录同步

描述：

上传实时生成的运动模式记录信息

1. 实时运动记录同步指令

方向：上行，指令ID：0x42

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据內容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x16</td><td></td></tr><tr><td>1</td><td>4</td><td>antic</td><td>時間戳</td><td></td></tr><tr><td>5</td><td>1</td><td>hr</td><td>心率</td><td></td></tr><tr><td>6</td><td>1</td><td>steps</td><td>步数</td><td></td></tr><tr><td>7</td><td>2</td><td>acti_count</td><td>活动当量</td><td></td></tr><tr><td>9</td><td>1</td><td>conf</td><td>心率值置信度</td><td></td></tr><tr><td>10</td><td>1</td><td>info</td><td>测量信息:bit0:type0: PPG心率1: ACC心率</td><td></td></tr></table>

# 2. 实时运动记录同步应答

方向：下行，指令ID：0xC2

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC2</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.22 历史活动信息同步

描述：

# 1. 历史活动信息同步指令

方向：上行，指令ID：0x43

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x43</td><td></td></tr><tr><td>1</td><td>2</td><td>restAmount</td><td>剩余记录组数</td><td></td></tr><tr><td>3</td><td>4</td><td>antic</td><td>时间戳</td><td></td></tr><tr><td>7</td><td>1</td><td>DeviceSta te</td><td>设备状态0x00: 绑定状态(Bind)0x01: 空闲状态(Idle)0x02: 佩戴状态(Wearing)0x03: 测量状态(Measuring)0x04: 在仓状态(Inbox)0x05: 工厂状态(Factory)0x06: 运动模式状态(Sports)</td><td></td></tr><tr><td>8</td><td>4</td><td>ActiveInfo</td><td>活动相关信息:PowerLevel:7bits电量百分比DailyActiveFlag:1Bit站立Flag</td><td>解析方式如下:如数据序列:{0xC9,0x1F,0x39,0xF4};可解析出:PowerLevel:100%DailyActiveFlag:1</td></tr><tr><td></td><td></td><td></td><td>Steps:13bit
步数
ActiveSeconds:11bit
站立时长</td><td>Steps:999
ActiveSeconds:500</td></tr><tr><td>12</td><td>5</td><td>Temp1</td><td>5分钟温度1A~1D
共4个温度值，每个占用
10bit</td><td>温度以-30℃为基准温度，0.1℃为单位；
解析方式如下：
如数据序列：</td></tr><tr><td>17</td><td>5</td><td>Temp2</td><td>5分钟温度2A~2D
共4个温度值，每个占用
10bit</td><td>{0x9D,0xA8,0x0A,0x2A,0x94};可解析
出：
TempA:630;TempB:640;TempC:650;TempD:660;
则对应TempA至TempD分别为33.0℃,
34.0℃, 35.0℃, 36.0℃</td></tr><tr><td>22</td><td>5</td><td>Temp3</td><td>5分钟温度3A~3D
共4个温度值，每个占用
10bit</td><td></td></tr><tr><td>...</td><td>...</td><td>......</td><td>[3]:[26]</td><td></td></tr></table>

# 2. 历史活动信息同步应答

方向：下行，指令ID：0xC3

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC3</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.23 历史活动信息同步V2

描述：适用于BOR02历史活动信息同步，传感器为两个

1. 历史活动信息同步指令

方向：上行，指令ID：0x47

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x47</td><td></td></tr><tr><td>1</td><td>2</td><td>restAmount</td><td>剩余记录组数</td><td></td></tr><tr><td>3</td><td>4</td><td>utc</td><td>时间戳</td><td></td></tr><tr><td>7</td><td>1</td><td>DeviceState</td><td>设备状态
0x00: 绑定状态(Bind)
0x01: 空闲状态(Idle)
0x02: 佩戴状态(Wearing)
0x03: 测量状态(Measuring)
0x04: 在仓状态(Inbox)
0x05: 工厂状态(Factory)
0x06: 运动模式状态(Sports)
0x07: 睡眠状态(Sleep)设备状态</td><td></td></tr><tr><td>8</td><td>4</td><td>ActiveInfo</td><td>活动相关信息:
PowerLevel:7bits
电量百分比
DailyActiveFlag:1Bit
站立Flag
Steps:13bit
步数
ActiveSeconds:11bit
站立时长</td><td></td></tr><tr><td>12</td><td>38</td><td>Temp</td><td>共15组温度数据，每组两个温度数据每个占用10bit
每5个字节可解析出2组温度数据，最后3个字节解析出一组温度数据
如前2个温度数据的序列:
{0x96,0x65,0xA9,0x6E,0x5C};
可解析出:
Temp1A:601; Temp1B:602;
Temp2A:603; Temp2B:604;
则对应温度值分别为30.1℃, 30.2℃, 30.3℃, 30.4℃</td><td>温度以-30℃为基准温度，0.1℃为单位</td></tr><tr><td></td><td></td><td>......</td><td>[3]:[50]</td><td></td></tr></table>

# 2. 历史活动信息同步应答

方向：下行，指令ID：0xC7  

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC7</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.24 离线OSA测量数据同步

描述：

设备主动同步离线的OSA原始数据给APP

# 1. 离线OSA测量数据同步指令

方向：上行，指令ID：0x48  

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x48</td><td></td></tr><tr><td>1</td><td>1</td><td>Len</td><td>包的长度: n+1</td><td></td></tr><tr><td>2</td><td>4</td><td>restLen</td><td>剩余PPG条数</td><td></td></tr><tr><td>6</td><td>4</td><td>startUTC</td><td>本段睡眠数据的起始时间UTC</td><td>单位為s</td></tr><tr><td>10</td><td>4</td><td>refUTC</td><td>以startUTC为相对时间,当前数据包中PPG离线数据均以此时间戳为基础时间以5HZ的频率进行递增</td><td>单位為ms</td></tr><tr><td>14</td><td>1</td><td>spo2</td><td>每10个PPG数据,即2s时间产生一个spo2血氧数据</td><td>一组OSA测量数据包含1个血氧值和10个PPG值,每个PPG值有3路PPG信号</td></tr><tr><td>15</td><td>3</td><td>led_G</td><td>绿光PPG信号</td><td></td></tr><tr><td>19</td><td>3</td><td>led_Red_Amb</td><td>红光PPG信号</td><td></td></tr><tr><td>21</td><td>3</td><td>led_IR</td><td>红外PPG信号</td><td></td></tr><tr><td>...</td><td>...</td><td>...</td><td>[11]:[17]为1个PPG数据,一组有10个PPG数据</td><td></td></tr><tr><td>106</td><td>1</td><td>spo2</td><td>第二组血氧数据</td><td></td></tr><tr><td>107</td><td>3</td><td>led_G</td><td>第二组绿光PPG信号</td><td></td></tr><tr><td>110</td><td>3</td><td>led_Read_Amb</td><td></td><td></td></tr><tr><td>113</td><td>3</td><td>led_IR</td><td></td><td></td></tr><tr><td></td><td></td><td></td><td>......</td><td></td></tr></table>

# 2. 离线OSA测量数据同步应答

描述：无需做应答回复，否则会影响离线数据的同步的效率

方向：下行，指令ID：0xC8

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xC8</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.25 自动运动特征记录同步

描述：上传存储在设备中的历史自动运动特征记录

# 1. 自动运动特征记录同步

方向：上行，指令ID：0x4A

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x4A</td><td></td></tr><tr><td>1</td><td>1</td><td>resetSector</td><td>剩余存储扇区数量</td><td></td></tr><tr><td>2</td><td>2</td><td>restSectorAmount</td><td>此区域除本数据帧的记录组数，剩余的记录组数</td><td></td></tr><tr><td>4</td><td>4</td><td>startUTC</td><td>此段运动的起始时间</td><td></td></tr><tr><td>8</td><td>4</td><td>UTC</td><td>时间戳</td><td></td></tr><tr><td>12</td><td>1</td><td>hr</td><td>心率</td><td></td></tr><tr><td>13</td><td>1</td><td>conf</td><td>心率值置信度</td><td></td></tr><tr><td>14</td><td>1</td><td>steps</td><td>步数</td><td></td></tr><tr><td>15</td><td>2</td><td>acti_count</td><td>活动当量</td><td></td></tr><tr><td>17</td><td>4</td><td>avg</td><td>特征</td><td></td></tr><tr><td>21</td><td>4</td><td>std</td><td>特征</td><td></td></tr><tr><td>25</td><td>4</td><td>peak</td><td>特征</td><td></td></tr><tr><td>29</td><td>4</td><td>trough</td><td>特征</td><td></td></tr><tr><td>33</td><td>4</td><td>frequency</td><td>特征</td><td></td></tr><tr><td>37</td><td>4</td><td>skewness</td><td>特征</td><td></td></tr><tr><td>41</td><td>4</td><td>kurtosis</td><td>特征</td><td></td></tr><tr><td>45</td><td>4</td><td>zero CROSS</td><td>特征</td><td></td></tr><tr><td>49</td><td>1</td><td>category</td><td>运动识别类型</td><td></td></tr><tr><td>50</td><td>1</td><td>info</td><td>测量信息</td><td></td></tr><tr><td></td><td></td><td></td><td>[8:50]......</td><td></td></tr></table>

# 2. 自动运动特征记录同步应答

方向：下行，指令ID：0xCA

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xCA</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.26 退出工厂模式指令

描述：

工厂模式下退出工厂指令

1. 退出工厂模式指令

方向：下行，指令ID：0x20

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x20</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x01: 退出工厂模式
其他: 无效</td><td></td></tr></table>

# 2. 退出工厂模式应答

方向：上行，指令ID：0xA0

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA0</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.27 进入船运指令

描述：

工厂模式下进入船运模式/休眠模式指令

# 1. 进入船运模式指令

方向：下行，指令ID：0x21

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x21</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x01: 进入船运模式
其他: 无效</td><td></td></tr></table>

# 2. 进入船运模式应答

方向：上行，指令ID：0xA1

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA1</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.28 PPG测试指令

描述：

# 1. PPG测试指令

方向：下行，指令ID：0x22

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x22</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00:关闭模块(调试)0x01:启动模块,接近检测(调试)0x02:启动模块,全速工作100HZ(调试)0x03:启动模块,全速工作,数据上传,启动后开始上传实时PPG数据100HZ(调试)0x04:启动模块,全速工作25HZ实时计算(调试)0x05:启动模块,全速工作,25HZ定时5min计算(调试)0x06:启动模块,全速工作,25HZ(调试)0x07:启动模块,全速工作,25HZ数据上传(调试)0x08:启动模块,全速工作,25HZ心率模式上传(采集)0x09:启动模块,全速工作,25HZ血氧模式上传(采集)0xA:启动模块,全速工作,100HZ心率模式上传(采集)0xB:启动模块,全速工作,100HZ血氧模式上传(采集)0xC:自检模式1(100HZ数据上传,led全灭,无idac)0xD:自检模式2(100HZ数据上传,led全亮,无idac)0xE:PD验证(厂线)0xF:启动模块,全速工作,OSAPPG数据上传(调试2代产品诊断)0x10:BP采集</td><td></td></tr></table>

# 2. PPG测试应答

方向：上行，指令ID：0xA2

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA2</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.29 加速度测试指令

描述：

# 1. 加速度测试指令

方向：下行，指令ID：0x23

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x23</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 关闭模块
0x01: 启动模块, 动作检测
0x02: 启动模块
0x03: 启动模块, 数据上传, 启动后开始上传实时加速度数据
0x10: 校准参数写入</td><td></td></tr><tr><td>2</td><td>3</td><td>Factor</td><td>XYZ三个轴向的校准值</td><td>Cmd为0x10时有效有符号8位</td></tr></table>

# 2. 加速度测试应答

方向：上行，指令ID：0xA3

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA3</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.30 陀螺仪测试指令

描述：

# 1. 陀螺仪测试指令

方向：下行，指令ID：0x2C

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x2C</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 关闭模块</td><td></td></tr></table>

# 2. 陀螺仪测试应答

方向：上行，指令ID：0xAC

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xAC</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.31 四元数测试指令

描述：

# 1. 四元数测试指令

方向：下行，指令ID：0x2C

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x2D</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 关闭模块
0x01: 启动模块
0x02: 数据上传</td><td></td></tr></table>

# 2. 四元数测试应答

方向：上行，指令ID：0xCD

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xCD</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.32 LED 测试指令

描述：

# 1. LED测试指令

方向：下行，指令ID：0x24

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x24</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>高4位表示LED的序号:0表示第0个灯低4位表示灯的状态:0x00:关闭0x01:常亮其他:待定</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 2. LED测试应答

方向：上行，指令ID：0xA4

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA4</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.33 电量测试指令

描述：

# 1. 电量测试指令

方向：下行，指令ID：0x26

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x26</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 获取当前电量信息
0x01: 启动ADC电压校准
0x02: 设置充电电流</td><td>0x01和0x02指令请谨慎使用</td></tr><tr><td></td><td></td><td></td><td>0x03: 获取Vin的电压信息
(Deprecated)</td><td></td></tr><tr><td>2</td><td>1</td><td>CC Level</td><td>0x01: 挡位-4: 14mA
0x02: 挡位-3: 16mA
0x03: 挡位-2: 18mA
0x04: 挡位-1: 20mA
0x05: 挡位0: 22mA (默认挡位)
0x06: 挡位1: 24mA
0x07: 挡位2: 26mA
0x08: 挡位3: 28mA
0x09: 挡位4: 30mA</td><td>Cmd为0x02时有效</td></tr></table>

# 2. 电量测试应答

方向：上行，指令ID：0xA6

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA6</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 无效</td><td></td></tr><tr><td>2</td><td>2</td><td>AD Data</td><td>当前电量检测 AD 值</td><td></td></tr><tr><td>4</td><td>2</td><td>Volt</td><td>当前电池电压值</td><td></td></tr><tr><td>6</td><td>1</td><td>Level</td><td>电量等级</td><td></td></tr><tr><td>2</td><td>2</td><td>VIN_AD_Dat a</td><td>当前Vin输入的电压
AD值
(Deprecated)</td><td>Cmd为0x03
的情况下有效</td></tr></table>

# 7.34 烧码指令

描述：

# 1. 烧码指令

方向：下行，指令ID：0x27

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x27</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 烧录 SN 码</td><td></td></tr><tr><td></td><td></td><td></td><td>0x01:烧录MAC码
0x02:尺寸码
0x03:颜色码
0x04:硬件版本号
其他:无效</td><td></td></tr><tr><td>2</td><td>1</td><td>LEN</td><td>码的长度</td><td></td></tr><tr><td>3</td><td>N</td><td>Code</td><td>根据Type定义下发指定的码</td><td></td></tr></table>

# 2. 烧码应答

方向：上行，指令ID：0xA7

<table><tr><td>位置</td><td>字節數</td><td>數據元</td><td>數據內容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA7</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.35 验证指令

描述：

# 1. 验证指令

方向：下行，指令ID：0x28

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x28</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: SN 验码
0x01: MAC码
0x02: 尺寸码
0x03: 颜色码
0x04: 硬件版本号
其他: 无效</td><td></td></tr></table>

# 2. 验证应答

方向：上行，指令ID：0xA8

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA8</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.36 温度测试指令

描述：

# 1. 温度测试指令

方向：下行，指令ID：0x29

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x29</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 获取当前温度
其他: 无效</td><td></td></tr></table>

# 2. 温度测试应答

方向：上行，指令ID：0xA9

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xA9</td><td></td></tr><tr><td>1</td><td>2</td><td>TempA</td><td>温度A</td><td>温度范围: -30°C~70°C, 单位 (0.1°C)</td></tr><tr><td>3</td><td>2</td><td>TempB</td><td>温度B</td><td>温度范围: -30°C~70°C, 单位 (0.1°C)</td></tr><tr><td>4</td><td>2</td><td>TempC</td><td>温度C</td><td>温度范围: -30°C~70°C, 单位 (0.1°C)</td></tr><tr><td>5</td><td>2</td><td>TempD</td><td>温度D</td><td>温度范围: -30°C~70°C, 单位 (0.1°C)</td></tr></table>

# 7.37蓝牙载波测试指令

描述：

# 1.蓝牙载波测试指令

方向：下行，指令ID：0x2A  

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x2A</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 启动蓝牙载波测试
其他: 无效</td><td></td></tr><tr><td>2</td><td>1</td><td>Channel</td><td>频段通道
(0-39)</td><td></td></tr><tr><td>3</td><td>1</td><td>StayTime</td><td>载波测试时长设置</td><td>单位(S)</td></tr></table>

# 2.蓝牙载波测试应答

方向：上行，指令ID：0xAA  

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xAA</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.38 充放电测试指令

描述：

# 1. 充放电测试指令

方向：下行，指令ID：0x2B  

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x2B</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00:强制结束充电0x01:强制启动充电0x02:充电至指定电压值0x03:放电至指定电压值0x04:结束充放电</td><td>强制启动、结束充电需指环设备处于对应的状态才能生效,如发送了结束充电指令,需要设备已处于充电状态下,才能正常执行,否则回返回失败的结果;且下次实际物理充电状态改变时,当前的强制操作会立刻失效,比如当前</td></tr><tr><td></td><td></td><td></td><td></td><td>处于强制启动充电状态,但是如果充电pin离开了,会立刻退回到Idle状态</td></tr><tr><td>2</td><td>2</td><td>volt</td><td>充电或者放电至此电压值</td><td>Cmd为0x02或者0x03时有效</td></tr></table>

# 2. 充放电测试应答

方向：上行，指令ID：0xAB

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xAB</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回0x01: 强制启动充电无效0x02: 强制结束充电无效0x03: 已达到充放电指定电压,无需进行充放电其他: 无效</td><td></td></tr><tr><td></td><td></td><td></td><td></td><td></td></tr></table>

# 7.39 功耗测试请求指令

描述：

产线专项测试下的功耗测试相关指令

1. 功耗测试请求指令

方向：下行，指令ID：0x30

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x30</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 停止功耗测试模式0x01: 进入功耗测试模式0x02: 请求功耗测试数据上传0x03: 测试结果同步下发</td><td></td></tr><tr><td>2</td><td>1</td><td>Status</td><td>0x00: 合格0x01: 不合格其他: 无效</td><td>Cmd=0x03时有效</td></tr></table>

# 2. 功耗测试请求信息同步应答

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x0B</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>bit 0~2:0x00: 设置成功0x01: 正常返回,ring还有数据未传完0x02: 功耗测试数据全部上传完成0x03: ring无任何数据0x04: 接收到CMD 0X03 返回其他: 异常bit 7:1: 还在测试中0: 测试结束</td><td>0x01~0x03(Cmd=0x02才返 回)</td></tr><tr><td>2</td><td>4</td><td>UTC</td><td></td><td>Cmd = 0x03有效</td></tr><tr><td>6</td><td>2</td><td>Volt</td><td>bit 15~13:000: 处于待机状态001: 处于半小时等待状态010: 处于low power状态011: 处于high power状态100: 其它测试bit 12~0:电压(单位mV)</td><td>Cmd = 0x03有效</td></tr><tr><td></td><td></td><td></td><td>......</td><td>[1]:[6]</td></tr></table>

# 3. 历史功耗测试信息同步应答

方向：上行，指令ID：0xB0

<table><tr><td>位置</td><td>字節數</td><td>數據元</td><td>數據內容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xB0</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.40 DebugTrace同步指令

描述：

HK主动上传存储在设备本地的路劲追踪信息

# 1. DebugTrace同步指令

方向：下行，指令ID：0x50

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x50</td><td></td></tr><tr><td>1</td><td>2</td><td>Byte</td><td>剩余字节数</td><td></td></tr><tr><td>3</td><td>n</td><td>DebugTracel nfo</td><td>指环存储的debugTrace信息,可能会收到多条应答包,需要将DebugTracelinfo拼接在一起</td><td></td></tr></table>

# 2. DebugTrace同步应答

方向：上行，指令ID：0xD0

<table><tr><td>位置</td><td>字節數</td><td>數據元</td><td>數據內容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xD0</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 7.41 DebugTrace请求指令

描述：

APP下发Debug Trace请求，获取存储在设备本地的路劲追踪信息

# 1. DebugTrace请求指令

方向：下行，指令ID：0x55

<table><tr><td>位置</td><td>字節數</td><td>數據元</td><td>數據內容</td><td>說明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x55</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 请求Debug Trace路劲追踪信息
其他: 接收失败</td><td></td></tr></table>

# 2. DebugTrace请求应答

方向：上行，指令ID：0xD5

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xD5</td><td></td></tr><tr><td>1</td><td>2</td><td>RestByte</td><td>剩余字节数</td><td></td></tr><tr><td>3</td><td>n</td><td>DebugTraceInfo</td><td>指环存储的debugTrace信息,可能会收到多条应答包,需要将DebugTraceInfo拼接在一起</td><td>eg</td></tr></table>

# 7.42 设备状态设置指令

工厂模式下设置状态指令

# 1. 设置状态指令

方向：下行，指令ID：0x56

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0x56</td><td></td></tr><tr><td>1</td><td>1</td><td>Cmd</td><td>0x00: 进入绑定状态0x01: 进入空闲状态0x02: 进入佩戴状态0x03: 进入测量状态0x04: 进入在仓状态0x05: 进入工厂测试状态0x06: 进入运动模式状态0x07: 进入用户睡眠状态0x08: 进入功耗测试状态0x09: 进入自检状态0x10: 进入串口烧录状态</td><td></td></tr></table>

0x11：进入深度休眠状态

0x12：进入船运状态

其他：无效

# 2. 进入状态设置应答

方向：上行，指令ID：0xD6

<table><tr><td>位置</td><td>字节数</td><td>数据元</td><td>数据内容</td><td>说明</td></tr><tr><td>0</td><td>1</td><td>ID</td><td>0xD6</td><td></td></tr><tr><td>1</td><td>1</td><td>Status</td><td>0x00: 正常返回
其他: 接收失败</td><td></td></tr></table>

# 8. OTA

# 8.1 OTA说明

APP通过下发OTA升级指令控制指环进入OTA升级模式，蓝牙断连，广播名更新为"xx_OTA";

APP或上位机通过将升级文件.gbl文件以二进制的形式通过蓝牙下发给指环设备以完成指环固件的OTA升级。

# 8.2 OTA蓝牙广播和蓝牙服务

指环设备进入OTA升级模式后，蓝牙广播MAC地址改为随机地址。

OTA蓝牙广播信息：OTA蓝牙广播中有设备原MAC地址，和设备固件版本号信息。

# 示例数据：

0xF8799900058A465230312E303339

# 解析结果：

解析为MAC地址：F8:79:99:00:05:8A  
解析版本号为：FR01.039


# OTA蓝牙服务

<table><tr><td>通道名</td><td>功能</td><td>属性</td><td>UUID</td></tr><tr><td>主服务</td><td>-</td><td>-</td><td>1D14D6EE-FD63-4FA1-BFA4-8F47B42119F0</td></tr><tr><td>OTA Control</td><td>用于升级过程中APP下发控制指令</td><td>W</td><td>F7BF3564-FD63-4E53-88A4-5E37E0326063</td></tr><tr><td>OTA Data</td><td>用于升级过程中下发升级文件包</td><td>W</td><td>984227F3-34FC-4045-A5D0-2C581F81A153</td></tr></table>


# 8.3 OTA 升级流程

```mermaid
sequenceDiagram
    APP->>Ring: 发送升级指令
    Ring-->>APP: OK
    activate Ring
    Ring->>APP: 蓝牙断连
    deactivate Ring
    APP->>Ring: 搜索1Z_OTA
    APP->>Ring: Ble Connect to Ring
    APP->>Ring: Set MTU
    APP->>Ring: Write 0x00(OTA Control通道)
    activate Ring
    Ring-->>APP: Write Respond
    deactivate Ring
    APP->>Ring: Write GBL file(OTA Data通道)
    APP->>Ring: ......
    APP->>Ring: Write 0x03(OTA Control通道)
    activate Ring
    Ring-->>APP: Write Respond
    deactivate Ring
    APP->>Ring: Write 0x04(OTA Control通道)/Disconnect
```

```mermaid
sequenceDiagram
    APP->>Ring: Ble Connect to Ring
    APP->>Ring: 发送升级指令
    Ring-->>APP: OK
    APP->>Ring: Set MTU
    APP->>Ring: Write 0x00(OTA Control通道)
    activate Ring
    Ring-->>APP: Write Respond
    deactivate Ring
    APP->>Ring: Write GBL file(OTA Data通道)
    APP->>Ring: ......
    APP->>Ring: Write 0x03(OTA Control通道)
    activate Ring
    Ring-->>APP: Write Respond
    deactivate Ring
    APP->>Ring: Write 0x04(OTA Control通道)/Disconnect
```

# 8.4 OTA 升级错误码
