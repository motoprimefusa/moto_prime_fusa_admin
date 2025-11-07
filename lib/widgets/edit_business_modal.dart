import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/comment_model.dart';
import 'package:moto_prime_fusa_admin/screens/product_management_screen.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:moto_prime_fusa_admin/services/storage_service.dart';
import 'package:moto_prime_fusa_admin/widgets/map_picker_widget.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:moto_prime_fusa_admin/widgets/schedule_editor_widget.dart';

class EditBusinessModal extends StatefulWidget {
  final BusinessModel? business;
  final BusinessService businessService;
  final List<String> businessTypes;

  const EditBusinessModal({
    super.key,
    this.business,
    required this.businessService,
    required this.businessTypes,
  });

  @override
  State<EditBusinessModal> createState() => _EditBusinessModalState();
}

class _EditBusinessModalState extends State<EditBusinessModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _newTypeController;
  late TextEditingController _authEmailController;
  late TextEditingController _authUidController;
  late TextEditingController _newCommentController;

  late String _selectedType;
  late GeoPoint _selectedLocation;
  late List<String> _imageUrls;
  late bool _isVisible;
  late bool _isPrivileged;
  bool _showNewTypeField = false;
  bool _isUploading = false;
  late Map<String, ScheduleDay> _schedule;

  @override
  void initState() {
    super.initState();
    final business = widget.business;

    _nameController = TextEditingController(text: business?.name ?? '');
    _descriptionController = TextEditingController(text: business?.description ?? '');
    _newTypeController = TextEditingController();
    _authEmailController = TextEditingController();
    _authUidController = TextEditingController(text: business?.authUid ?? '');
    _newCommentController = TextEditingController();

    _selectedType = business?.businessType ?? (widget.businessTypes.isNotEmpty ? widget.businessTypes.first : '');
    _selectedLocation = business?.location ?? const GeoPoint(4.3431, -74.3703);
    _imageUrls = List<String>.from(business?.imageUrls ?? []);
    _isVisible = business?.isVisible ?? true;
    _isPrivileged = business?.isPrivileged ?? false;
    _schedule = Map<String, ScheduleDay>.from(business?.schedule ?? BusinessModel.defaultSchedule());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _newTypeController.dispose();
    _authEmailController.dispose();
    _authUidController.dispose();
    _newCommentController.dispose();
    super.dispose();
  }

  Future<void> _uploadImage() async {
    final storageService = context.read<StorageService>();
    final XFile? file = await storageService.pickImageFromGallery();
    if (file == null) return;

    setState(() => _isUploading = true);
    try {
      final String tempId = widget.business?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
      final String downloadUrl = await storageService.uploadBusinessImage(file, tempId);

      if (!mounted) return;
      setState(() {
        _imageUrls.add(downloadUrl);
        _isUploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error al subir imagen: $e")));
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    String finalType = _selectedType;
    if (_showNewTypeField && _newTypeController.text.isNotEmpty) {
      finalType = _newTypeController.text.trim().toLowerCase();
      await widget.businessService.createBusinessType(finalType);
    }

    final updatedData = {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'businessType': finalType,
      'location': _selectedLocation,
      'imageUrls': _imageUrls,
      'isVisible': _isVisible,
      'isPrivileged': _isPrivileged,
      'authUid': _authUidController.text.trim(),
      'schedule': _schedule.map((key, value) => MapEntry(key, value.toJson())),
      'email': _authEmailController.text.trim(),
    };

    try {
      if (widget.business == null) {
        await widget.businessService.createBusiness(updatedData);
      } else {
        await widget.businessService.updateBusiness(widget.business!.id, updatedData);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Comercio guardado exitosamente"), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al guardar: $e"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Dialog(
      child: Container(
        width: size.width * 0.8,
        height: size.height * 0.9,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.business == null ? "Registrar Nuevo Comercio" : "Editar Comercio",
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildSection(
                        title: "Información General",
                        icon: Icons.info_outline,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(labelText: "Nombre del Comercio"),
                              validator: (value) => (value == null || value.isEmpty) ? "El nombre es requerido" : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _descriptionController,
                              decoration: const InputDecoration(labelText: "Descripción"),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 16),
                            _buildTypeSelector(),
                          ],
                        ),
                      ),
                      _buildSection(
                        title: "Horarios de Atención",
                        icon: Icons.schedule,
                        child: ScheduleEditorWidget(
                          initialSchedule: _schedule,
                          onScheduleChanged: (newSchedule) => setState(() => _schedule = newSchedule),
                        ),
                      ),
                      _buildSection(
                        title: "Ubicación",
                        icon: Icons.location_on_outlined,
                        child: SizedBox(
                          height: 300,
                          child: MapPickerWidget(
                            initialLocation: _selectedLocation,
                            onLocationChanged: (newLatLng) {
                              _selectedLocation = GeoPoint(newLatLng.latitude, newLatLng.longitude);
                            },
                          ),
                        ),
                      ),
                      _buildSection(
                        title: "Imágenes y Cuenta de Propietario",
                        icon: Icons.account_circle_outlined,
                        child: Column(
                          children: [
                            _buildImageUploader(),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _authUidController,
                              decoration: const InputDecoration(labelText: "Auth UID del Propietario", hintText: "Pegar UID de Firebase Auth"),
                              validator: (value) => (value == null || value.isEmpty) ? "El Auth UID es requerido" : null,
                            ),
                          ],
                        ),
                      ),
                      _buildSection(
                        title: "Ajustes",
                        icon: Icons.settings_outlined,
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text("Visible en la App Cliente"),
                              subtitle: const Text("Si está apagado, el comercio no aparecerá en la app de clientes."),
                              value: _isVisible,
                              onChanged: (value) => setState(() => _isVisible = value),
                            ),
                            SwitchListTile(
                              title: const Text("Privilegiado / Destacado"),
                              subtitle: const Text("Si está encendido, aparecerá al inicio de la lista en la app cliente."),
                              value: _isPrivileged,
                              onChanged: (value) => setState(() => _isPrivileged = value),
                            ),
                          ],
                        ),
                      ),
                      if (widget.business != null)
                        _buildSection(
                          title: "Gestión Avanzada",
                          icon: Icons.build_circle_outlined,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              ElevatedButton.icon(
                                icon: const Icon(Icons.shopping_cart_outlined),
                                label: const Text("Gestionar Productos"),
                                onPressed: () {
                                  Navigator.of(context).push(MaterialPageRoute(
                                    builder: (context) => ProductManagementScreen(
                                      business: widget.business!,
                                    ),
                                  ));
                                },
                              ),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.comment_outlined),
                                label: const Text("Ver Comentarios"),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                                onPressed: () => _showCommentsDialog(context),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Cancelar"),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: _submitForm,
                    icon: const Icon(Icons.save),
                    label: const Text("Guardar Comercio"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required IconData icon, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const Divider(),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedType,
          items: [
            ...widget.businessTypes.map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(type.substring(0, 1).toUpperCase() + type.substring(1)),
                )),
            const DropdownMenuItem(
              value: "___crear_nuevo___",
              child: Text("Crear nuevo tipo...", style: TextStyle(fontStyle: FontStyle.italic)),
            ),
          ],
          onChanged: (value) {
            setState(() {
              if (value == "___crear_nuevo___") {
                _showNewTypeField = true;
              } else {
                _showNewTypeField = false;
                _selectedType = value!;
              }
            });
          },
          decoration: const InputDecoration(labelText: "Tipo de Comercio"),
        ),
        if (_showNewTypeField)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: TextFormField(
              controller: _newTypeController,
              decoration: const InputDecoration(labelText: "Nombre del Nuevo Tipo", hintText: "Ej: supermercado"),
              validator: (value) => (_showNewTypeField && (value == null || value.isEmpty)) ? "El tipo es requerido" : null,
            ),
          ),
      ],
    );
  }

  Widget _buildImageUploader() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Imágenes del Comercio", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SizedBox(
            height: 100,
            child: _imageUrls.isEmpty
                ? const Center(child: Text("No hay imágenes."))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _imageUrls.length,
                    itemBuilder: (context, index) {
                      final url = _imageUrls[index];
                      return Stack(
                        alignment: Alignment.topRight,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(right: 8.0),
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8.0),
                              image: DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => setState(() => _imageUrls.removeAt(index)),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          _isUploading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton.icon(
                  onPressed: _uploadImage,
                  icon: const Icon(Icons.upload_file),
                  label: const Text("Subir Foto"),
                ),
        ],
      ),
    );
  }

  void _showCommentsDialog(BuildContext context) {
    final businessService = context.read<BusinessService>();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Comentarios de ${widget.business!.name}"),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newCommentController,
                        decoration: const InputDecoration(labelText: "Añadir comentario (prueba)"),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: () {
                        if (_newCommentController.text.isNotEmpty) {
                          businessService.addTestComment(
                            widget.business!.id,
                            _newCommentController.text,
                            5.0,
                          );
                          _newCommentController.clear();
                        }
                      },
                    )
                  ],
                ),
                const Divider(),
                SizedBox(
                  height: 300,
                  child: StreamBuilder<List<CommentModel>>(
                    stream: businessService.streamComments(widget.business!.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(child: Text("No hay comentarios."));
                      }
                      final comments = snapshot.data!;
                      return ListView.builder(
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment = comments[index];
                          return ListTile(
                            title: Text(comment.userName),
                            subtitle: Text(comment.comment),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("(${comment.rating.toStringAsFixed(1)} ★)"),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => businessService.deleteComment(widget.business!.id, comment.id),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Cerrar")),
          ],
        );
      },
    );
  }
}
