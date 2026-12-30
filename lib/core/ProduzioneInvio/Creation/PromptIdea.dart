/// Idea di prompt suggerita da «Mi sento fortunato».
class PromptIdea {
  const PromptIdea({
    required this.prompt,
    required this.inspiredPosts,
    required this.features,
  });

  final String prompt;
  final List<String> inspiredPosts;
  final List<String> features;
}
