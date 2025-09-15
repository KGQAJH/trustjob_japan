class OcrResult {
  final String? name;
  final String? owner;
  final String? bizNo;     // 숫자만
  final String? bizNoRaw;  // 원본(하이픈 포함)
  final String? address;
  final String? openDate;
  final String? fileUrl;

  OcrResult({
    this.name,
    this.owner,
    this.bizNo,
    this.bizNoRaw,
    this.address,
    this.openDate,
    this.fileUrl,
  });

  factory OcrResult.fromJson(Map<String, dynamic> json) {
    final d = (json['data'] ?? {}) as Map<String, dynamic>;
    return OcrResult(
      name: d['name'] as String?,
      owner: d['owner'] as String?,
      bizNo: d['bizNo'] as String?,
      bizNoRaw: d['bizNoRaw'] as String?,
      address: d['address'] as String?,
      openDate: d['openDate'] as String?,
      fileUrl: d['fileUrl'] as String?,
    );
  }
}
