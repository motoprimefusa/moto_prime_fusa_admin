import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/comment_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:moto_prime_fusa_admin/services/database_service.dart';
import 'package:moto_prime_fusa_admin/widgets/map_picker_widget.dart';
import 'package:provider/provider.dart';

class EditBusinessModal extends StatefulWidget {
  final BusinessModel? business;
  final BusinessService businessService;

  const EditBusinessModal({
    super.key,
    this.business,
    required this.businessService,
  });

  @override
  State<EditBusinessModal> createState() => _EditBusinessModalState();
}

class _EditBusinessModalState extends State<EditBusinessModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _newTypeController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  late TextEditingController _imageUrlController;

  String? _selectedType;
  List<String> _imageUrls = [];
  bool _isVisible = true;
  bool _isPrivileged = false;
  bool _isLoading = false;
  bool _showNewTypeField = false;

  late GeoPoint _selectedLocation;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.business?.name ?? '');
    _descriptionController = TextEditingController(text: widget.business?.description ?? '');
    _newTypeController = TextEditingController();
    _imageUrlController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();

    _selectedLocation = widget.business?.location ?? const GeoPoint(0, 0);
    _selectedType = widget.business?.businessType;
    _imageUrls = List<String>.from(widget.business?.imageUrls ?? []);
    _isVisible = widget.business?.isVisible ?? true;
    _isPrivileged = widget.business?.isPrivileged ?? false;

    // Cargar email si existe el negocio
    if (widget.business != null) {
      context.read<DatabaseService>().getUserStream(widget.business!.authUid).first.then((user) {
        if (mounted && user != null) {
          _emailController.text = user.email;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _newTypeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedType == null || _selectedType!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Por favor, selecciona o crea un tipo de comercio."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (widget.business == null) {
        // --- CREAR NUEVO ---
        if (_imageUrls.isEmpty) {
          _imageUrls.add("https://placehold.co/600x400/orange/white?text=${_nameController.text.replaceAll(' ', '+')}");
        }

        final result = await widget.businessService.createBusiness(
          name: _nameController.text,
          businessType: _selectedType!,
          description: _descriptionController.text,
          location: _selectedLocation,
          imageUrls: _imageUrls,
          email: _emailController.text,
          password: _passwordController.text,
        );

        if (!mounted) return; // ✅ Evita usar context si el widget fue desmontado

        if (result == "Success") {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Comercio creado con éxito. Recuerda crear su usuario en Firebase Auth y vincular el UID.",
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 5),
            ),
          );
        } else {
          throw Exception(result);
        }
      } else {
        // --- ACTUALIZAR EXISTENTE ---
        BusinessModel updatedBusiness = BusinessModel(
          uid: widget.business!.uid,
          authUid: widget.business!.authUid,
          name: _nameController.text,
          businessType: _selectedType!,
          description: _descriptionController.text,
          location: _selectedLocation,
          imageUrls: _imageUrls,
          isVisible: _isVisible,
          isPrivileged: _isPrivileged,
          averageRating: widget.business!.averageRating,
        );

        await widget.businessService.updateBusiness(updatedBusiness);
        await widget.businessService.updateBusinessCredentials(widget.business!.authUid, _emailController.text);

        if (!mounted) return;

        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Comercio actualizado con éxito"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addImageUrl() {
    if (_imageUrlController.text.isNotEmpty && _imageUrlController.text.startsWith('http')) {
      setState(() {
        _imageUrls.add(_imageUrlController.text);
        _imageUrlController.clear();
      });
    }
  }

  void _showCommentsDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Comentarios de ${widget.business!.name}"),
          content: SizedBox(
            width: 400,
            height: 500,
            child: StreamBuilder<List<CommentModel>>(
              stream: widget.businessService.streamComments(widget.business!.uid),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                if (snapshot.data!.isEmpty) return const Center(child: Text("No hay comentarios."));
                return ListView(
                  children: snapshot.data!.map((comment) {
                    return Card(
                      child: ListTile(
                        title: Text(comment.userName),
                        subtitle: Text(comment.comment),
                        leading: CircleAvatar(child: Text(comment.rating.toString())),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            widget.businessService.deleteComment(widget.business!.uid, comment.uid);
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => widget.businessService.addTestComment(widget.business!.uid),
              child: const Text("Añadir Comentario de Prueba"),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cerrar"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isCreating = widget.business == null;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCreating ? "Registrar Nuevo Comercio" : "Editar Comercio",
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              Text("Información General", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Nombre del Comercio"),
                validator: (value) => (value == null || value.isEmpty) ? "Campo requerido" : null,
              ),
              const SizedBox(height: 16),

              _buildTypeSelector(),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: "Descripción"),
                maxLines: 3,
                validator: (value) => (value == null || value.isEmpty) ? "Campo requerido" : null,
              ),
              const SizedBox(height: 16),

              Text("Ubicación (Google Maps)", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              ClipRRect(
                borderRadius: BorderRadius.circular(12.0),
                child: MapPickerWidget(
                  initialLocation: _selectedLocation,
                  onLocationChanged: (LatLng newLatLng) {
                    _selectedLocation = GeoPoint(newLatLng.latitude, newLatLng.longitude);
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Haz clic en el mapa o arrastra el pin para seleccionar la ubicación exacta.",
                style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              Text("Fotos del Local (URLs)", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              Wrap(
                spacing: 8.0,
                children: _imageUrls.map((url) {
                  return Chip(
                    label: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
                    onDeleted: () => setState(() => _imageUrls.remove(url)),
                  );
                }).toList(),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _imageUrlController,
                      decoration: const InputDecoration(labelText: "Añadir URL de imagen", hintText: "https://..."),
                      keyboardType: TextInputType.url,
                      onFieldSubmitted: (_) => _addImageUrl(),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.add_link), onPressed: _addImageUrl),
                ],
              ),
              const SizedBox(height: 16),

              Text("Login del Comercio", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: "Email del Comercio (para su login)"),
                keyboardType: TextInputType.emailAddress,
                validator: (value) => (value == null || !value.contains('@')) ? "Email inválido" : null,
              ),
              const SizedBox(height: 16),

              if (isCreating)
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: "Contraseña (min. 6 car.)"),
                  obscureText: true,
                  validator: (value) => (isCreating && (value == null || value.length < 6))
                      ? "Mínimo 6 caracteres"
                      : null,
                )
              else
                const Text(
                  "La contraseña solo puede ser cambiada por el comercio o desde Firebase Auth.",
                  style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                ),
              const SizedBox(height: 16),

              if (!isCreating) ...[
                Text("Ajustes del Comercio", style: Theme.of(context).textTheme.titleMedium),
                const Divider(height: 20),

                SwitchListTile(
                  title: const Text("Visible en la app cliente"),
                  subtitle: const Text("Si se desactiva, el comercio no aparecerá."),
                  value: _isVisible,
                  onChanged: (val) => setState(() => _isVisible = val),
                ),
                SwitchListTile(
                  title: const Text("Privilegiado"),
                  subtitle: const Text("El comercio aparecerá en la parte superior."),
                  value: _isPrivileged,
                  onChanged: (val) => setState(() => _isPrivileged = val),
                ),
                const SizedBox(height: 16),

                Text("Comentarios y Calificaciones (${widget.business!.averageRating.toStringAsFixed(1)} ★)",
                    style: Theme.of(context).textTheme.titleMedium),
                const Divider(height: 20),
                OutlinedButton.icon(
                  icon: const Icon(Icons.comment),
                  label: const Text("Ver/Moderar Comentarios"),
                  onPressed: _showCommentsDialog,
                ),
              ],

              const SizedBox(height: 24),

              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text("Cancelar"),
                    ),
                    FilledButton(
                      onPressed: _submitForm,
                      child: Text(isCreating ? "Registrar" : "Guardar Cambios"),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return StreamBuilder<List<String>>(
      stream: widget.businessService.streamBusinessTypes(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final types = snapshot.data ?? [];

        if (_selectedType != null && !types.contains(_selectedType) && !_showNewTypeField) {
          types.add(_selectedType!);
        }

        if (types.isEmpty && !_showNewTypeField) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _showNewTypeField = true);
          });
        }

        return Column(
          children: [
            if (!_showNewTypeField && types.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: const InputDecoration(labelText: "Tipo de Comercio"),
                items: [
                  ...types.map((type) => DropdownMenuItem(value: type, child: Text(type))),
                  const DropdownMenuItem(
                    value: "__NEW__",
                    child: Text("Crear nuevo tipo...", style: TextStyle(fontStyle: FontStyle.italic)),
                  ),
                ],
                onChanged: (value) {
                  if (value == "__NEW__") {
                    setState(() {
                      _showNewTypeField = true;
                      _selectedType = null;
                    });
                  } else {
                    setState(() => _selectedType = value);
                  }
                },
                validator: (value) => (value == null || value.isEmpty) ? "Selecciona un tipo" : null,
              ),

            if (_showNewTypeField || types.isEmpty)
              TextFormField(
                controller: _newTypeController,
                decoration: InputDecoration(
                  labelText: "Nuevo Tipo de Comercio",
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () {
                      if (_newTypeController.text.isNotEmpty) {
                        final newType = _newTypeController.text.toLowerCase().trim();
                        widget.businessService.addBusinessType(newType);
                        setState(() {
                          _selectedType = newType;
                          _showNewTypeField = false;
                          _newTypeController.clear();
                        });
                      }
                    },
                  ),
                  prefixIcon: (types.isNotEmpty)
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _showNewTypeField = false),
                        )
                      : null,
                ),
                validator: (value) {
                  if (_showNewTypeField && (value == null || value.isEmpty) && _selectedType == null) {
                    return "Crea un tipo o cancélalo";
                  }
                  return null;
                },
              ),
          ],
        );
      },
    );
  }
}
