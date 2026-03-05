enum PrStatus { open, draft, merged, closed }

enum ReviewStatus { approved, changesRequested, awaitingReview, noReviewers }

class PullRequest {
  final int number;
  final String title;
  final String url;
  final String repoNameWithOwner;
  final PrStatus status;
  final ReviewStatus reviewStatus;
  final int commentCount;
  final DateTime updatedAt;
  final String? authorLogin;
  final String? authorAvatarUrl;

  const PullRequest({
    required this.number,
    required this.title,
    required this.url,
    required this.repoNameWithOwner,
    required this.status,
    required this.reviewStatus,
    required this.commentCount,
    required this.updatedAt,
    this.authorLogin,
    this.authorAvatarUrl,
  });

  PullRequest copyWith({
    int? number,
    String? title,
    String? url,
    String? repoNameWithOwner,
    PrStatus? status,
    ReviewStatus? reviewStatus,
    int? commentCount,
    DateTime? updatedAt,
    String? authorLogin,
    String? authorAvatarUrl,
  }) {
    return PullRequest(
      number: number ?? this.number,
      title: title ?? this.title,
      url: url ?? this.url,
      repoNameWithOwner: repoNameWithOwner ?? this.repoNameWithOwner,
      status: status ?? this.status,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      commentCount: commentCount ?? this.commentCount,
      updatedAt: updatedAt ?? this.updatedAt,
      authorLogin: authorLogin ?? this.authorLogin,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
    );
  }
}
