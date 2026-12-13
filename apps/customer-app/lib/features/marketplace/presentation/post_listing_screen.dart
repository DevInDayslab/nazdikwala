import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../data/listing_models.dart';
import '../data/marketplace_repository.dart';
import 'listing_card.dart';
import 'marketplace_gate.dart';
import 'my_ads_screen.dart';

const _maxPhotos = 4;

class PostListingScreen extends ConsumerStatefulWidget {
  const PostListingScreen({super.key, this.editing});

  final Listing? editing;

  @override
  ConsumerState<PostListingScreen> createState() => _PostListingScreenState();
}

class _PostListingScreenState extends ConsumerState<PostListingScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.editing?.title);
  late final _price = TextEditingController(
    text: widget.editing == null || widget.editing!.isFree
        ? ''
        : '${widget.editing!.price}',
  );
  late final _description = TextEditingController(
    text: widget.editing?.description,
  );
  late final _locality = TextEditingController(
    text: widget.editing?.locality ?? _savedLocality(),
  );
  late var _free = widget.editing?.isFree ?? false;
  late var _category = widget.editing?.category;
  late var _condition = widget.editing?.condition;

  /// Already uploaded photos (when editing), then newly picked ones.
  late final _kept = [...?widget.editing?.images];
  final _picked = <XFile>[];
  var _saving = false;

  int get _photoCount => _kept.length + _picked.length;

  String _savedLocality() {
    final place = ref.read(onboardingProvider);
    return [
      place.street,
      place.city,
    ].where((part) => part.trim().isNotEmpty).join(', ');
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _description.dispose();
    _locality.dispose();
    super.dispose();
  }

  Future<void> _addPhotos(ImageSource source) async {
    final picker = ImagePicker();
    // Compressed by the platform picker before anything is uploaded.
    const side = 1920.0;
    const quality = 75;
    try {
      final List<XFile> photos;
      if (source == ImageSource.camera) {
        final shot = await picker.pickImage(
          source: source,
          maxWidth: side,
          maxHeight: side,
          imageQuality: quality,
        );
        photos = [?shot];
      } else {
        photos = await picker.pickMultiImage(
          maxWidth: side,
          maxHeight: side,
          imageQuality: quality,
        );
      }
      if (!mounted) return;
      setState(() => _picked.addAll(photos.take(_maxPhotos - _photoCount)));
    } on PlatformException catch (error) {
      if (mounted) showError(context, error.message ?? 'Could not add photos');
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.images),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _addPhotos(source);
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    final problem = _photoCount == 0
        ? 'Add at least one photo'
        : _category == null
        ? 'Choose a category'
        : _condition == null
        ? 'Choose the condition'
        : null;
    if (problem != null) showError(context, problem);
    if (!valid || problem != null) return;
    if (!await ensureMarketplaceTerms(context, ref) || !mounted) return;

    setState(() => _saving = true);
    final repository = ref.read(marketplaceRepositoryProvider);
    try {
      final uploaded = [
        for (final photo in _picked) await repository.uploadPhoto(photo),
      ];
      final here = ref.read(currentCoordinatesProvider);
      final editing = widget.editing;
      final body = <String, dynamic>{
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'category': _category,
        'condition': _condition,
        'price': _free ? 0 : int.parse(_price.text),
        'isFree': _free,
        'images': [..._kept, ...uploaded],
        'locality': _locality.text.trim(),
        'latitude': editing?.latitude ?? here.latitude,
        'longitude': editing?.longitude ?? here.longitude,
      };
      if (editing == null) {
        await repository.create(body);
      } else {
        await repository.update(editing.id, body);
      }
      if (!mounted) return;
      refreshListings(ref);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(editing == null ? 'Your ad is live' : 'Ad updated'),
        ),
      );
      context.pop();
    } on Exception catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return MarketplacePage(
      title: widget.editing == null ? 'Sell an item' : 'Edit ad',
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: r.screenPadding,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Photos ($_photoCount/$_maxPhotos)'),
                    _photos(),
                    _label('Title'),
                    TextFormField(
                      controller: _title,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'What are you selling?',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 3
                          ? 'Enter a title'
                          : null,
                    ),
                    _label('Price'),
                    TextFormField(
                      controller: _price,
                      enabled: !_free,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        hintText: _free ? 'Free' : 'Amount',
                      ),
                      validator: (value) =>
                          !_free && (int.tryParse(value ?? '') ?? 0) < 1
                          ? 'Enter a price'
                          : null,
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Free / Giveaway',
                        style: AppText.body(context),
                      ),
                      value: _free,
                      onChanged: (value) => setState(() => _free = value),
                    ),
                    _label('Category'),
                    _chips(
                      listingCategories,
                      _category,
                      (value) => _category = value,
                    ),
                    _label('Condition'),
                    _chips(
                      listingConditions,
                      _condition,
                      (value) => _condition = value,
                    ),
                    _label('Description'),
                    TextFormField(
                      controller: _description,
                      maxLength: 1000,
                      minLines: 4,
                      maxLines: 8,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Age, condition, what is included',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 10
                          ? 'Write at least 10 characters'
                          : null,
                    ),
                    _label('Locality'),
                    TextFormField(
                      controller: _locality,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Kewra Bagh, Bhopal',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 2
                          ? 'Enter your locality'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.homePadding.left,
                r.rw(8),
                r.homePadding.left,
                r.rw(10),
              ),
              child: PrimaryButton(
                label: widget.editing == null ? 'Post ad' : 'Save changes',
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: EdgeInsets.only(top: context.r.rw(14), bottom: context.r.rw(8)),
    child: Text(text, style: AppText.title(context)),
  );

  Widget _chips(
    List<String> values,
    String? selected,
    ValueChanged<String> onSelected,
  ) => Wrap(
    spacing: context.r.rw(8),
    runSpacing: context.r.rw(8),
    children: [
      for (final value in values)
        ChoiceChip(
          label: Text(value),
          selected: value == selected,
          onSelected: (_) => setState(() => onSelected(value)),
          showCheckmark: false,
          selectedColor: AppColors.navy,
          backgroundColor: AppColors.tile,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          labelStyle: AppText.label(
            context,
            color: value == selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
    ],
  );

  Widget _photos() {
    final r = context.r;
    final size = r.rw(88);

    Widget tile(Widget child, VoidCallback onRemove) => SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            top: 0,
            right: 0,
            child: IconButton.filled(
              tooltip: 'Remove photo',
              visualDensity: VisualDensity.compact,
              iconSize: r.iconSm,
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
              onPressed: onRemove,
              icon: const Icon(LucideIcons.x, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    return Wrap(
      spacing: r.rw(10),
      runSpacing: r.rw(10),
      children: [
        for (final url in _kept)
          tile(ListingPhoto(url: url), () => setState(() => _kept.remove(url))),
        for (final photo in _picked)
          tile(
            ClipRRect(
              borderRadius: BorderRadius.circular(r.radiusLg),
              child: ColoredBox(
                color: AppColors.tile,
                child: Image.file(
                  File(photo.path),
                  fit: BoxFit.contain,
                  cacheWidth: 400,
                ),
              ),
            ),
            () => setState(() => _picked.remove(photo)),
          ),
        if (_photoCount < _maxPhotos)
          Semantics(
            button: true,
            label: 'Add photos',
            child: InkWell(
              onTap: _choosePhotoSource,
              borderRadius: BorderRadius.circular(r.radiusLg),
              child: Ink(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: AppColors.tile,
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
                child: const Icon(LucideIcons.imagePlus, color: AppColors.navy),
              ),
            ),
          ),
      ],
    );
  }
}
