import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:provider/provider.dart';
import 'package:moto_prime_fusa_admin/services/storage_service.dart';
import 'package:image_picker/image_picker.dart';

class EditProductModal extends StatefulWidget {
  final ProductModel? product;
  final String businessId;
  final BusinessService businessService;
  final List<String> productTypes;
  final bool isRestaurant; 

  const EditProductModal({
    super.key,
    this.product,
    required this.businessId,
    required this.businessService,
    required this.productTypes,
    this.isRestaurant = false,
  });

  @override
  State<EditProductModal> createState() => _EditProductModalState();
}

class _EditProductModalState extends State<EditProductModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _newTypeController;
  late TextEditingController _priceNormalController;
  late TextEditingController _priceComboController;
  late TextEditingController _discountPriceController;
  late TextEditingController _ingredientController;
  late TextEditingController _imageUrlController;

  late String _selectedType;
  bool _showNewTypeField = false;
  late List<String> _ingredients;
  late bool _isVisible;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    final product = widget.product;

    _nameController = TextEditingController(text: product?.name ?? '');
    _newTypeController = TextEditingController();
    _priceNormalController = TextEditingController(text: product?.priceNormal.toStringAsFixed(0) ?? '0');
    _priceComboController = TextEditingController(text: product?.priceCombo?.toStringAsFixed(0) ?? '');
    _discountPriceController = TextEditingController(text: product?.discountPrice?.toStringAsFixed(0) ?? '');
    _ingredientController = TextEditingController();
    _imageUrlController = TextEditingController(text: product?.imageUrl ?? '');

    _selectedType = product?.productType ?? (widget.productTypes.isNotEmpty ? widget.productTypes.first : '');
    _ingredients = List<String>.from(product?.ingredients ?? []);
    _isVisible = product?.isVisible ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _newTypeController.dispose();
    _priceNormalController.dispose();
    _priceComboController.dispose();
    _discountPriceController.dispose();
    _ingredientController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _uploadImage() async {
    final storageService = context.read<StorageService>();
    final XFile? file = await storageService.pickImageFromGallery();
    if (file == null) return;

    setState(() => _isUploading = true);
    
    try {
      final String productName = _nameController.text.isNotEmpty ? _nameController.text : "producto_sin_nombre";
      final String downloadUrl = await storageService.uploadProductImage(file, widget.businessId, productName);

      if (!mounted) return; // ✅ evita usar context si ya se desmontó

      setState(() {
        _imageUrlController.text = downloadUrl;
        _isUploading = false;
      });
    } catch (e) {
      if (!mounted) return; // ✅ seguridad extra
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al subir imagen: $e")),
      );
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    String finalType = _selectedType;
    if (_showNewTypeField && _newTypeController.text.isNotEmpty) {
      finalType = _newTypeController.text.trim().toLowerCase();
      await widget.businessService.createProductType(widget.businessId, finalType);
    }

    final double priceNormal = double.tryParse(_priceNormalController.text) ?? 0.0;
    final double? priceCombo = widget.isRestaurant && _priceComboController.text.isNotEmpty
        ? double.tryParse(_priceComboController.text)
        : null;
    final double? discountPrice = _discountPriceController.text.isNotEmpty
        ? double.tryParse(_discountPriceController.text)
        : null;

    final product = ProductModel(
      id: widget.product?.id ?? '',
      name: _nameController.text.trim(),
      productType: finalType,
      imageUrl: _imageUrlController.text.trim(),
      ingredients: _ingredients,
      priceNormal: priceNormal,
      priceCombo: priceCombo,
      discountPrice: discountPrice,
      isVisible: _isVisible,
    );

    try {
      if (widget.product == null) {
        await widget.businessService.createProduct(widget.businessId, product);
      } else {
        await widget.businessService.updateProduct(widget.businessId, product);
      }

      if (!mounted) return; // ✅ evita usar context si ya se desmontó
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return; // ✅ seguridad extra
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al guardar: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? "Registrar Producto" : "Editar Producto"),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageUploader(),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: "Nombre del Producto"),
                  validator: (value) => (value == null || value.isEmpty) ? "El nombre es requerido" : null,
                ),
                const SizedBox(height: 16),
                _buildTypeSelector(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceNormalController,
                        decoration: const InputDecoration(labelText: "Precio Normal", prefixText: "\$ "),
                        keyboardType: TextInputType.number,
                        validator: (value) => (value == null || value.isEmpty) ? "El precio es requerido" : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _discountPriceController,
                        decoration: const InputDecoration(labelText: "Precio Descuento (Opcional)", prefixText: "\$ ", hintText: "Ej: 8000"),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                if (widget.isRestaurant)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: TextFormField(
                      controller: _priceComboController,
                      decoration: const InputDecoration(labelText: "Precio Combo (Opcional)", prefixText: "\$ "),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                const SizedBox(height: 24),
                _buildIngredientEditor(),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text("Visible en la App Cliente"),
                  value: _isVisible,
                  onChanged: (value) => setState(() => _isVisible = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Cancelar")),
        ElevatedButton(onPressed: _submitForm, child: const Text("Guardar Producto")),
      ],
    );
  }

  Widget _buildImageUploader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Foto del Producto", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: _isUploading
              ? const Center(child: CircularProgressIndicator())
              : _imageUrlController.text.isEmpty
                  ? const Center(child: Icon(Icons.image_not_supported, color: Colors.grey, size: 50))
                  : Image.network(
                      _imageUrlController.text,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.error, color: Colors.red)),
                    ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _uploadImage,
          icon: const Icon(Icons.upload_file),
          label: const Text("Cambiar Foto"),
        ),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedType,
          items: [
            ...widget.productTypes.map((type) => DropdownMenuItem(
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
          decoration: const InputDecoration(labelText: "Tipo de Producto"),
        ),
        if (_showNewTypeField)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: TextFormField(
              controller: _newTypeController,
              decoration: const InputDecoration(labelText: "Nombre del Nuevo Tipo", hintText: "Ej: hamburguesas"),
              validator: (value) => (_showNewTypeField && (value == null || value.isEmpty)) ? "El tipo es requerido" : null,
            ),
          ),
      ],
    );
  }

  Widget _buildIngredientEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Ingredientes (Opcional)", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _ingredientController,
                decoration: const InputDecoration(labelText: "Añadir ingrediente"),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () {
                if (_ingredientController.text.isNotEmpty) {
                  setState(() {
                    _ingredients.add(_ingredientController.text.trim());
                    _ingredientController.clear();
                  });
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          children: _ingredients.map((ingredient) {
            return Chip(
              label: Text(ingredient),
              onDeleted: () {
                setState(() {
                  _ingredients.remove(ingredient);
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
