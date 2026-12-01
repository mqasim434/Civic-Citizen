import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/civic_brand.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/post_controller.dart';
import '../models/location_pick_result.dart';
import '../models/post_model.dart';
import 'location_picker_view.dart';
import 'package:civic_citizen/shared/widgets/wave_header.dart';

class CreatePostView extends StatefulWidget {
  const CreatePostView({super.key});

  @override
  State<CreatePostView> createState() => _CreatePostViewState();
}

class _CreatePostViewState extends State<CreatePostView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _contactController = TextEditingController();
  final _locationController = TextEditingController();
  final _categoryOtherController = TextEditingController();
  final _conditionController = TextEditingController();
  PostModule _module = PostModule.lost;
  int _step = 0;
  bool _leavePage = false;
  String? _category;
  final List<File> _images = [];
  double? _latitude;
  double? _longitude;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _contactController.dispose();
    _locationController.dispose();
    _categoryOtherController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final remaining = 5 - _images.length;
    if (remaining <= 0) return;
    final files = await context.read<PostController>().pickImages(
          limit: remaining,
        );
    if (!mounted || files.isEmpty) return;
    setState(() => _images.addAll(files.take(remaining)));
    if (files.length > remaining && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A post can have up to 5 photos')),
      );
    }
  }

  void _goToStep(int step) {
    final next = step.clamp(0, 2);
    if (next == _step) return;
    if (next > _step &&
        _step == 0 &&
        (_titleController.text.trim().isEmpty ||
            _descController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a title and description')),
      );
      return;
    }
    setState(() => _step = next);
  }

  void _closePage() {
    setState(() => _leavePage = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    final user = auth.user;
    if (user == null) return;
    context.read<PostController>().clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one image')),
      );
      return;
    }
    final loc = _locationController.text.trim();
    if (loc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location is required')),
      );
      return;
    }
    final id = await context.read<PostController>().createPost(
          module: _module,
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          authorId: user.uid,
          authorName: user.displayName ?? user.email ?? 'User',
          contactNumber: _contactController.text.trim(),
          category: _category,
          categoryCustom: _category == 'Other'
              ? _categoryOtherController.text.trim().isEmpty
                  ? null
                  : _categoryOtherController.text.trim()
              : null,
          location: loc,
          latitude: _latitude,
          longitude: _longitude,
          itemCondition: _isLendBorrow(_module)
              ? (_conditionController.text.trim().isEmpty
                  ? null
                  : _conditionController.text.trim())
              : null,
          images: _images,
        );
    if (!mounted) return;
    if (id != null) _closePage();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = _categoriesForModule(_module);
    return PopScope(
      canPop: _step == 0 || _leavePage,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _step == 0) return;
        setState(() => _step -= 1);
      },
      child: Scaffold(
      appBar: AppBar(
        flexibleSpace: const WaveHeaderBackground(),
        bottom: const WaveHeaderSpacer(),
        title: const Text('Create Post'),
        leading: BackButton(
          onPressed: () {
            if (_step > 0) {
              _goToStep(_step - 1);
            } else {
              _closePage();
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Close',
            onPressed: _closePage,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _StepDot(
                    index: 1,
                    label: 'Details',
                    active: _step >= 0,
                    onTap: () => _goToStep(0),
                  ),
                  _StepDot(
                    index: 2,
                    label: 'Photos',
                    active: _step >= 1,
                    onTap: () => _goToStep(1),
                  ),
                  _StepDot(
                    index: 3,
                    label: 'Location',
                    active: _step >= 2,
                    onTap: () => _goToStep(2),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_step == 0) ...[
                Text('Select Category', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final m in PostModule.values)
                      CivicCategoryTile(
                        icon: civicIconForLabel(
                          m == PostModule.resources ? 'Rescue' : m.label,
                        ),
                        label: m == PostModule.resources ? 'Rescue' : m.label,
                        selected: _module == m,
                        onTap: () => setState(() {
                          _module = m;
                          _category = null;
                          _categoryOtherController.clear();
                          if (!_isLendBorrow(m)) _conditionController.clear();
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              if (_step == 0 && categories.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Select')),
                    ...categories.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                  ],
                  onChanged: (c) => setState(() {
                    _category = c;
                    if (c != 'Other') _categoryOtherController.clear();
                  }),
                ),
                if (_category == 'Other') ...[
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _categoryOtherController,
                    label: 'Describe your category',
                    hint: 'e.g. Musical instruments',
                    validator: (v) {
                      if (_category != 'Other') return null;
                      if (v == null || v.trim().isEmpty) {
                        return 'Please describe the Other category';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 20),
              ],
              if (_step == 2 && _isLendBorrow(_module)) ...[
                AppTextField(
                  controller: _conditionController,
                  label: 'Item condition',
                  hint: 'e.g. Good, Like new, Fair',
                ),
                const SizedBox(height: 20),
              ],
              if (_step == 0)
              AppTextField(
                controller: _titleController,
                label: 'Title',
                hint: 'Brief title for your post',
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              if (_step == 0)
              AppTextField(
                controller: _descController,
                label: 'Description',
                hint: 'Describe the item or request',
                maxLines: 4,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              if (_step == 2)
              AppTextField(
                controller: _contactController,
                label: 'Contact number',
                hint: 'Your phone number',
                keyboardType: TextInputType.phone,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              if (_step == 2)
              AppTextField(
                controller: _locationController,
                label: 'Location',
                hint: 'Type address or pick on map',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Location is required' : null,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.map_rounded),
                  tooltip: 'Pick on map',
                  onPressed: () async {
                    final result = await Navigator.of(context).push<LocationPickResult>(
                      MaterialPageRoute(
                        builder: (_) => const LocationPickerView(),
                      ),
                    );
                    if (result != null && mounted) {
                      setState(() {
                        _locationController.text = result.address;
                        _latitude = result.latitude;
                        _longitude = result.longitude;
                      });
                    }
                  },
                ),
              ),
              if (_step == 1) ...[
              const SizedBox(height: 24),
              Text(
                'Photos',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._images.asMap().entries.map((e) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              e.value,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () => setState(() => _images.removeAt(e.key)),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, size: 16, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      )),
                  if (_images.length < 5)
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.colorScheme.outline.withValues(alpha: 0.5),
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.add_photo_alternate_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
              ],
              const SizedBox(height: 24),
              Consumer<PostController>(
                builder: (_, pc, __) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pc.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          pc.error!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        if (_step > 0) ...[
                          Expanded(
                            child: AppButton(
                              label: 'Back',
                              outlined: true,
                              onPressed: pc.isLoading
                                  ? null
                                  : () => _goToStep(_step - 1),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: _step < 2
                              ? AppButton(
                                  label: _step == 0
                                      ? 'Next: Add Photos'
                                      : 'Next: Location',
                                  onPressed: () => _goToStep(_step + 1),
                                )
                              : AppButton(
                                  label: 'Create post',
                                  loading: pc.isLoading,
                                  onPressed: _submit,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  List<String> _categoriesForModule(PostModule m) {
    switch (m) {
      case PostModule.lost:
      case PostModule.found:
        return ['Keys', 'Wallet', 'Phone', 'Documents', 'Bag', 'Other'];
      case PostModule.charity:
        return ['Clothes', 'Books', 'Food', 'Furniture', 'Electronics', 'Other'];
      case PostModule.resources:
        return ['Conveyance', 'Study materials', 'Tools', 'Other'];
      case PostModule.lend:
      case PostModule.borrow:
        return ['Electronics', 'Books', 'Accessories', 'Tools', 'Other'];
    }
  }

  bool _isLendBorrow(PostModule m) =>
      m == PostModule.lend || m == PostModule.borrow;
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = active
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: active
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHigh,
            child: Text(
              '$index',
              style: TextStyle(
                color: active ? Colors.white : theme.colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
