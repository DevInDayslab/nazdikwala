import 'package:flutter/material.dart';

/// Size every banner is drawn at. Exported at 3x, i.e. 1170 x 480.
const bannerSize = Size(390, 160);

enum BannerMode { template, poster }

enum BannerField {
  kicker('Small heading', 18, 'WEDDING SEASON'),
  line1('Headline', 16, 'Fresh styles'),
  line2('Headline, second line', 16, 'just landed'),
  offer('Offer', 8, '50%'),
  subline('Supporting line', 32, 'New arrivals this week'),
  word('Background word', 8, 'SALE'),
  cta('Button text', 16, 'Visit shop');

  const BannerField(this.label, this.limit, this.sample);

  final String label;
  final int limit;

  /// Shown in the preview until the vendor types their own.
  final String sample;
}

enum BannerTemplate {
  spotlight('Spotlight', [BannerField.line1, BannerField.line2]),
  showcase('Showcase', [BannerField.line1, BannerField.line2]),
  offer('Mega offer', [BannerField.kicker, BannerField.offer]),
  arch('Festive arch', [
    BannerField.kicker,
    BannerField.line1,
    BannerField.line2,
  ]),
  coupon('Coupon', [BannerField.line1, BannerField.line2, BannerField.offer]),
  word('Big word', [BannerField.line1, BannerField.line2, BannerField.word]);

  const BannerTemplate(this.label, this._own);

  final String label;
  final List<BannerField> _own;

  List<BannerField> get fields => [
    ..._own,
    BannerField.subline,
    BannerField.cta,
  ];

  BannerField get required =>
      this == offer ? BannerField.offer : BannerField.line1;
}

class BannerColor {
  const BannerColor(this.name, this.base, this.accent);

  final String name;
  final Color base;
  final Color accent;
}

const bannerColors = [
  BannerColor('Teal', Color(0xFF0F766E), Color(0xFFFDE68A)),
  BannerColor('Orange', Color(0xFFC2410C), Color(0xFFFFE3A3)),
  BannerColor('Purple', Color(0xFF4C1D95), Color(0xFFFCD34D)),
  BannerColor('Navy', Color(0xFF1E2A6E), Color(0xFFFFB25C)),
  BannerColor('Maroon', Color(0xFF9F1239), Color(0xFFFFD9A0)),
  BannerColor('Blue', Color(0xFF1D4ED8), Color(0xFFFDE047)),
];

String colorHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// What the vendor is building.
class BannerDraft {
  BannerMode mode = BannerMode.template;
  BannerTemplate template = BannerTemplate.spotlight;
  BannerColor color = bannerColors.first;
  final controllers = {
    for (final field in BannerField.values) field: TextEditingController(),
  };
  String? photoPath;

  /// The photo has a transparent background, so it can float free.
  bool cutout = false;
  String? posterPath;
  Color posterColor = bannerColors.first.base;

  String text(BannerField field) => controllers[field]!.text.trim();

  /// Typed text, or the sample so the preview never looks empty.
  String shown(BannerField field) =>
      text(field).isEmpty ? field.sample : text(field);

  Color get slideColor => mode == BannerMode.poster ? posterColor : color.base;

  String? get problem {
    if (mode == BannerMode.poster) {
      return posterPath == null ? 'Upload your poster first' : null;
    }
    if (photoPath == null) return 'Add a photo to your banner';
    if (text(template.required).isEmpty) {
      return 'Fill in "${template.required.label}"';
    }
    return null;
  }

  /// Read out by screen readers in place of the text in the picture.
  String title(String shopName) {
    if (mode == BannerMode.poster) return shopName;
    final parts = [
      for (final field in template.fields)
        if (field != BannerField.cta && field != BannerField.word) text(field),
    ].where((part) => part.isNotEmpty);
    return parts.isEmpty ? shopName : parts.join(' ');
  }

  Map<String, dynamic> toJson() => mode == BannerMode.poster
      ? {'mode': 'POSTER', 'color': colorHex(posterColor)}
      : {
          'mode': 'TEMPLATE',
          'templateId': template.name,
          'color': colorHex(color.base),
          for (final field in template.fields)
            if (text(field).isNotEmpty) field.name: text(field),
        };

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}
