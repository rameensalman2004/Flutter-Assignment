import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/course_controller.dart';
import '../models/course_model.dart';
import '../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

/// A single form used for both creating a new course and editing an
/// existing one. When [existingCourse] is provided, the fields are
/// pre-filled and submitting performs an UPDATE (PUT) instead of a
/// CREATE (POST).
class CourseFormScreen extends StatefulWidget {
  final CourseModel? existingCourse;

  const CourseFormScreen({super.key, this.existingCourse});

  bool get isEditing => existingCourse != null;

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existingCourse?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.existingCourse?.description ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final controller = context.read<CourseController>();

    final bool success;
    if (widget.isEditing) {
      final updated = widget.existingCourse!.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      success = await controller.updateCourse(updated);
    } else {
      success = await controller.addCourse(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.errorMessage ?? 'Something went wrong'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Course' : 'Add Course')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.isEditing
                      ? 'Update the course details below'
                      : 'Fill in the details for the new course',
                  style: const TextStyle(fontSize: 15, color: Colors.grey),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _titleController,
                  label: 'Course Title',
                  prefixIcon: Icons.title,
                  validator: (v) => Validators.validateNotEmpty(v, 'Title'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _descriptionController,
                  label: 'Description',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 4,
                  validator: (v) => Validators.validateNotEmpty(v, 'Description'),
                ),
                const SizedBox(height: 26),
                PrimaryButton(
                  label: widget.isEditing ? 'Save Changes' : 'Add Course',
                  loading: _isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
