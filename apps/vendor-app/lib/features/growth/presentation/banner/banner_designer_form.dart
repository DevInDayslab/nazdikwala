import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import 'banner_canvas.dart';
import 'banner_design.dart';

/// Layout, colour, photo and text for a homepage banner.
class BannerDesignerForm extends StatelessWidget {
  const BannerDesignerForm({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.onPickPhoto,
    required this.onPickPoster,
  });

  final BannerDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onPickPhoto;
  final VoidCallback onPickPoster;

  @override
  Widget build(BuildContext context) {
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<BannerMode>(
          segments: const [
            ButtonSegment(value: BannerMode.template, label: Text('Template')),
            ButtonSegment(value: BannerMode.poster, label: Text('My poster')),
          ],
          selected: {draft.mode},
          onSelectionChanged: (value) {
            draft.mode = value.first;
            onChanged();
          },
        ),
        if (draft.mode == BannerMode.poster) ...[
          heading('Your poster'),
          Text(
            'A finished 1170 x 480 design. It is shown exactly as it is.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('banner_pick_poster'),
            onPressed: onPickPoster,
            icon: const Icon(LucideIcons.upload, size: 18),
            label: Text(
              draft.posterPath == null ? 'Upload poster' : 'Change poster',
            ),
          ),
        ] else ...[
          heading('Design'),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: BannerTemplate.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final template = BannerTemplate.values[i];
                final selected = template == draft.template;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: template.label,
                  child: GestureDetector(
                    onTap: () {
                      draft.template = template;
                      onChanged();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 136,
                          height: 60,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              width: 2,
                              color: selected
                                  ? AppColors.brandOrange
                                  : Colors.transparent,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: FittedBox(
                              fit: BoxFit.cover,
                              child: BannerCanvas(
                                draft: draft,
                                template: template,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          template.label,
                          textScaler: TextScaler.noScaling,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          heading('Colour'),
          Wrap(
            spacing: 4,
            children: [
              for (final color in bannerColors)
                Semantics(
                  button: true,
                  selected: color == draft.color,
                  label: color.name,
                  child: InkResponse(
                    onTap: () {
                      draft.color = color;
                      onChanged();
                    },
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color.base,
                            shape: BoxShape.circle,
                          ),
                          child: color == draft.color
                              ? const Icon(
                                  LucideIcons.check,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          heading('Photo'),
          OutlinedButton.icon(
            key: const Key('banner_pick_photo'),
            onPressed: onPickPhoto,
            icon: const Icon(LucideIcons.image, size: 18),
            label: Text(draft.photoPath == null ? 'Add photo' : 'Change photo'),
          ),
          heading('Text'),
          for (final field in draft.template.fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TextField(
                key: Key('banner_${field.name}'),
                controller: draft.controllers[field],
                maxLength: field.limit,
                onChanged: (_) => onChanged(),
                decoration: InputDecoration(
                  labelText: field == draft.template.required
                      ? field.label
                      : '${field.label} (optional)',
                  hintText: field.sample,
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 18),
      ],
    );
  }
}
