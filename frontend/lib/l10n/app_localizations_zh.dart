// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'CertStoreSentry';

  @override
  String get connectTitle => '连接 CertStoreSentry';

  @override
  String get connectSubtitle => '客户端从 Go API 读取证书清单和 findings，绝不会访问私钥。';

  @override
  String get apiBaseUrl => 'API 基础地址';

  @override
  String get token => 'Bearer 令牌（回环连接可选）';

  @override
  String get tokenHint => '错误信息和日志会隐藏令牌。';

  @override
  String get timeout => '请求超时（秒）';

  @override
  String get testConnection => '测试连接';

  @override
  String get save => '保存';

  @override
  String get connectionSuccess => '已连接后端';

  @override
  String get connectionFailure => '无法连接';

  @override
  String get localConnection => '本地回环连接';

  @override
  String get remoteConnection => '远程连接';

  @override
  String get insecureRemoteWarning => '远程 HTTP 未加密。请通过可信反向代理使用 HTTPS。';

  @override
  String get schemaIncompatible => '后端 API schema 与当前客户端不兼容。';

  @override
  String get dashboard => '概览';

  @override
  String get scans => '扫描';

  @override
  String get certificates => '证书';

  @override
  String get findings => '发现项';

  @override
  String get baselines => '基线';

  @override
  String get settings => '设置';

  @override
  String get about => '关于与诊断';

  @override
  String get retry => '重试';

  @override
  String get loading => '正在加载…';

  @override
  String get offline => '后端不可用。请检查连接后重试。';

  @override
  String get noData => '暂无数据';

  @override
  String get noScans => '尚未保存扫描。';

  @override
  String get noCertificates => '没有证书符合当前筛选条件。';

  @override
  String get noFindings => '没有 finding 符合当前筛选条件；这不代表系统绝对安全。';

  @override
  String get noBaselines => '尚未创建批准状态基线。';

  @override
  String get startScan => '开始扫描';

  @override
  String get scanStarted => '扫描已开始';

  @override
  String get scanInProgress => '已有扫描正在进行。';

  @override
  String get status => '状态';

  @override
  String get platform => '平台';

  @override
  String get startedAt => '开始时间';

  @override
  String get completedAt => '完成时间';

  @override
  String get certificateCount => '证书数';

  @override
  String get installationCount => '安装记录';

  @override
  String get rootCa => '根 CA';

  @override
  String get intermediateCa => '中间 CA';

  @override
  String get endEntity => '终端证书';

  @override
  String get critical => '严重';

  @override
  String get high => '高';

  @override
  String get medium => '中';

  @override
  String get low => '低';

  @override
  String get info => '信息';

  @override
  String get expired => '已过期';

  @override
  String get expiring30 => '30 天内到期';

  @override
  String get expiring60 => '31–60 天到期';

  @override
  String get expiring90 => '61–90 天到期';

  @override
  String get notYetValid => '尚未生效';

  @override
  String get recentScans => '最近扫描';

  @override
  String get recentChanges => '最近证书变化';

  @override
  String get storeDistribution => '证书库与 scope 分布';

  @override
  String get signatureAlgorithms => '签名算法';

  @override
  String get publicKeyAlgorithms => '公钥算法';

  @override
  String get search => '搜索';

  @override
  String get filter => '筛选';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get subject => 'Subject';

  @override
  String get issuer => 'Issuer';

  @override
  String get serial => '序列号';

  @override
  String get sha256 => 'SHA-256 指纹';

  @override
  String get sha1 => 'SHA-1 指纹';

  @override
  String get validFrom => '生效时间';

  @override
  String get validUntil => '到期时间';

  @override
  String get remainingDays => '剩余天数';

  @override
  String get algorithm => '算法';

  @override
  String get key => '公钥';

  @override
  String get basicConstraints => 'Basic Constraints';

  @override
  String get keyUsage => 'Key Usage';

  @override
  String get extendedKeyUsage => 'Extended Key Usage';

  @override
  String get san => 'Subject Alternative Names';

  @override
  String get selfSigned => '自签名';

  @override
  String get ca => '证书颁发机构';

  @override
  String get trustStatus => '原生信任状态';

  @override
  String get locations => '安装位置';

  @override
  String get firstSeen => '首次发现';

  @override
  String get lastSeen => '最近发现';

  @override
  String get relatedFindings => '关联 findings';

  @override
  String get baselineStatus => '基线状态';

  @override
  String get copy => '复制';

  @override
  String get copied => '已复制';

  @override
  String get details => '详情';

  @override
  String get rule => '规则';

  @override
  String get fact => '观察事实';

  @override
  String get evidence => '证据';

  @override
  String get riskExplanation => '风险说明';

  @override
  String get manualReview => '人工核查建议';

  @override
  String get needsReviewNote => 'needs_review 表示需要核查，不是恶意判定。';

  @override
  String get createBaseline => '创建基线';

  @override
  String get baselineName => '基线名称';

  @override
  String get diff => '比较';

  @override
  String get verify => '校验';

  @override
  String get verified => '摘要已校验';

  @override
  String get baselineExplanation => '基线记录某一时刻的批准状态，不是公共 CA 真相清单。';

  @override
  String get confirm => '确认';

  @override
  String get cancel => '取消';

  @override
  String get theme => '主题';

  @override
  String get systemTheme => '跟随系统';

  @override
  String get lightTheme => '浅色';

  @override
  String get darkTheme => '深色';

  @override
  String get language => '语言';

  @override
  String get chinese => '简体中文';

  @override
  String get english => 'English';

  @override
  String get clearCache => '清除本地缓存';

  @override
  String get cacheCleared => '本地缓存已清除';

  @override
  String get backendVersion => '后端版本';

  @override
  String get frontendVersion => '前端版本';

  @override
  String get schemaVersion => 'API schema 版本';

  @override
  String get privacy => '隐私';

  @override
  String get noPrivateKeys => '客户端绝不会请求、读取或保存证书私钥，默认也不会请求公开 PEM。';

  @override
  String get docs => '文档';

  @override
  String get license => '开源许可证';

  @override
  String get diagnostics => '连接诊断';

  @override
  String get testAgain => '运行诊断';

  @override
  String get responseTime => '响应时间';

  @override
  String get connectionType => '连接类型';

  @override
  String get local => '本地';

  @override
  String get remote => '远程';

  @override
  String get insecure => '未加密';

  @override
  String get secure => '已加密';

  @override
  String get endpoint => '端点';

  @override
  String get exportJson => '导出已加载 JSON';

  @override
  String get exportCsv => '导出已加载 CSV';

  @override
  String get exportScopeLoaded => '导出仅包含客户端当前已加载的记录。';

  @override
  String get page => '页';

  @override
  String get previous => '上一页';

  @override
  String get next => '下一页';

  @override
  String get rowsPerPage => '每页数量';

  @override
  String get sort => '排序';

  @override
  String get all => '全部';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get unknown => '未知';

  @override
  String get openDocumentation => '打开文档';

  @override
  String get scanFailed => '扫描失败';

  @override
  String get compareScans => '比较扫描';

  @override
  String get fromScan => '起始扫描';

  @override
  String get toScan => '目标扫描';

  @override
  String get added => '新增';

  @override
  String get removed => '删除';

  @override
  String get changed => '位置或信任状态变化';

  @override
  String get riskScore => '风险分数';

  @override
  String get ascending => '升序';

  @override
  String get descending => '降序';

  @override
  String get approved => '已批准';

  @override
  String get notInLatestBaseline => '不在最新基线中';

  @override
  String get notEvaluated => '未评估';

  @override
  String get store => '证书库';

  @override
  String get scope => '范围';

  @override
  String get incompatibleSchema => '后端 API schema 与当前客户端不兼容。';
}
