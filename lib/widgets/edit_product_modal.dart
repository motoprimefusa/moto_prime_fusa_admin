import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';

class EditProductModal extends StatefulWidget {
  final BusinessService businessService;
  final String businessUid;
  final ProductModel? product;
  final bool isRestaurant;

  const EditProductModal({
    super.key,
    required this.businessService,
    required this.businessUid,
    this.product,
    required this.isRestaurant,
  });

  @override
  State<EditProductModal> createState() => _EditProductModalState();
}

class _EditProductModalState extends State<EditProductModal> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _imageUrlController;
  late TextEditingController _priceNormalController;
  late TextEditingController _priceComboController;
  late TextEditingController _discountPriceController;
  late TextEditingController _newTypeController;
  late TextEditingController _ingredientController;

  String? _selectedType;
  bool _showNewTypeField = false;
  List<String> _ingredients = [];
  bool _isVisible = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _imageUrlController = TextEditingController(text: widget.product?.imageUrl ?? '');
    _priceNormalController = TextEditingController(text: widget.product?.priceNormal.toStringAsFixed(0) ?? '');
    _priceComboController = TextEditingController(text: widget.product?.priceCombo?.toStringAsFixed(0) ?? '');
    _discountPriceController = TextEditingController(text: widget.product?.discountPrice?.toStringAsFixed(0) ?? '');
    _newTypeController = TextEditingController();
    _ingredientController = TextEditingController();

    _selectedType = widget.product?.productType;
    _ingredients = List<String>.from(widget.product?.ingredients ?? []);
    _isVisible = widget.product?.isVisible ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _imageUrlController.dispose();
    _priceNormalController.dispose();
    _priceComboController.dispose();
    _discountPriceController.dispose();
    _newTypeController.dispose();
    _ingredientController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedType == null || _selectedType!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Por favor, selecciona o crea un tipo de producto."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    double? priceCombo = double.tryParse(_priceComboController.text);
    double? discountPrice = double.tryParse(_discountPriceController.text);

    final productToSave = ProductModel(
      uid: widget.product?.uid ?? '',
      name: _nameController.text,
      productType: _selectedType!,
      imageUrl: _imageUrlController.text.isNotEmpty
          ? _imageUrlController.text
          : "https://placehold.co/400x400/orange/white?text=${_nameController.text.replaceAll(' ', '+')}",
      ingredients: _ingredients,
      priceNormal: double.tryParse(_priceNormalController.text) ?? 0.0,
      priceCombo: priceCombo,
      discountPrice: (discountPrice == 0) ? null : discountPrice,
      isVisible: _isVisible,
    );

    try {
      if (widget.product == null) {
        await widget.businessService.addProduct(widget.businessUid, productToSave);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Producto creado con éxito"), backgroundColor: Colors.green),
        );
      } else {
        await widget.businessService.updateProduct(widget.businessUid, productToSave);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Producto actualizado con éxito"), backgroundColor: Colors.green),
        );
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error al guardar: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addIngredient() {
    if (_ingredientController.text.isNotEmpty) {
      setState(() {
        _ingredients.add(_ingredientController.text.trim());
        _ingredientController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCreating = widget.product == null;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCreating ? "Registrar Producto" : "Editar Producto",
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Nombre del Producto"),
                validator: (value) => (value == null || value.isEmpty) ? "Campo requerido" : null,
              ),
              const SizedBox(height: 16),

              _buildTypeSelector(),

              const SizedBox(height: 16),
              TextFormField(
                controller: _imageUrlController,
                decoration: const InputDecoration(labelText: "URL de la Foto del Producto (Opcional)"),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 16),

              Text("Precios", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              TextFormField(
                controller: _priceNormalController,
                decoration: const InputDecoration(labelText: "Precio Normal", prefixText: "\$"),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) =>
                    (double.tryParse(value ?? '') == null) ? "Número inválido" : null,
              ),

              if (widget.isRestaurant)
                TextFormField(
                  controller: _priceComboController,
                  decoration: const InputDecoration(labelText: "Precio Combo (Opcional)", prefixText: "\$"),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),

              if (!isCreating)
                TextFormField(
                  controller: _discountPriceController,
                  decoration: const InputDecoration(
                    labelText: "Precio con Descuento (Opcional)",
                    prefixText: "\$",
                    hintText: "Poner 0 o dejar vacío para quitar",
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              const SizedBox(height: 16),

              Text("Ingredientes", style: Theme.of(context).textTheme.titleMedium),
              const Divider(height: 20),

              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: _ingredients
                    .map((ing) => Chip(
                          label: Text(ing),
                          onDeleted: () => setState(() => _ingredients.remove(ing)),
                        ))
                    .toList(),
              ),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _ingredientController,
                      decoration: const InputDecoration(labelText: "Añadir ingrediente"),
                      onFieldSubmitted: (_) => _addIngredient(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _addIngredient,
                  ),
                ],
              ),

              if (!isCreating) ...[
                const SizedBox(height: 16),
                Text("Ajustes", style: Theme.of(context).textTheme.titleMedium),
                const Divider(height: 20),
                SwitchListTile(
                  title: const Text("Visible en la app cliente"),
                  subtitle: const Text("Si se desactiva, el producto no aparecerá."),
                  value: _isVisible,
                  onChanged: (val) => setState(() => _isVisible = val),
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
                      onPressed: () {
                        if (mounted) Navigator.of(context).pop();
                      },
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
      stream: widget.businessService.streamProductTypes(widget.businessUid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final types = List<String>.from(snapshot.data ?? []);
        if (_selectedType != null && !types.contains(_selectedType!) && !_showNewTypeField) {
          types.add(_selectedType!);
        }

        if (types.isEmpty && !_showNewTypeField && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _showNewTypeField = true);
          });
        }

        return Column(
          children: [
            if (!_showNewTypeField && types.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: const InputDecoration(labelText: "Tipo de Producto"),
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
                validator: (value) =>
                    (value == null || value.isEmpty) ? "Selecciona un tipo" : null,
              ),
            if (_showNewTypeField || types.isEmpty)
              TextFormField(
                controller: _newTypeController,
                decoration: InputDecoration(
                  labelText: "Nuevo Tipo de Producto",
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () {
                      final newType = _newTypeController.text.trim();
                      if (newType.isNotEmpty) {
                        widget.businessService.addProductType(widget.businessUid, newType);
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
                  if (_showNewTypeField &&
                      (value == null || value.isEmpty) &&
                      _selectedType == null) {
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
