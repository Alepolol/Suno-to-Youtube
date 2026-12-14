/// The shape of the video frame (the "aspect ratio").
enum VideoShape {
  /// Same shape as your picture. A portrait photo makes a portrait video,
  /// so there are no bars at all.
  original('Same as photo', null, null),

  /// Normal YouTube video. Fills the screen in landscape.
  landscape('16:9', 1920, 1080),

  /// Tall, phone-shaped. Fills the screen when holding the phone upright.
  portrait('9:16', 1080, 1920),

  /// Square, like an album cover.
  square('1:1', 1080, 1080),

  /// Slightly tall, like an Instagram post.
  fourFive('4:5', 1080, 1350);

  const VideoShape(this.label, this.width, this.height);
  final String label;
  final int? width;
  final int? height;

  /// Width divided by height, for the on-screen preview. Null = follow the photo.
  double? get ratio => width == null ? null : width! / height!;
}

/// What to do when the picture's shape doesn't match the frame.
enum FitStyle {
  /// Blurred copy of the picture fills the empty space.
  blur('Blur fill'),

  /// Black bars fill the empty space.
  black('Black bars'),

  /// Zoom in until the frame is full. Edges of the picture get cut off.
  crop('Zoom to fill');

  const FitStyle(this.label);
  final String label;
}
