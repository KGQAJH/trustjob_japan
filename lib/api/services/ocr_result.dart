class OcrResult {
  final String? name;
  final String? owner;
  final String? bizNo;
  final String? address;
  final String? openDate;
  final String? fileUrl; // 서버가 S3 URL 함께 주는 경우

  OcrResult({
    this.name,
    this.owner,
    this.bizNo,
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
      address: d['address'] as String?,
      openDate: d['openDate'] as String?,
      fileUrl: d['fileUrl'] as String?,
    );
  }
}
