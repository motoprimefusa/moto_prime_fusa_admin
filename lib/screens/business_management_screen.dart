import 'dart:async';
import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:moto_prime_fusa_admin/widgets/edit_business_modal.dart';
import 'package:provider/provider.dart';
import 'package:moto_prime_fusa_admin/screens/product_management_screen.dart';

class BusinessManagementScreen extends StatefulWidget {
  const BusinessManagementScreen({super.key});

  @override
  State<BusinessManagementScreen> createState() => _BusinessManagementScreenState();
}

class _BusinessManagementScreenState extends State<BusinessManagementScreen> {
  List<String> _businessTypes = [];
  late StreamSubscription _typesSubscription;

  @override
  void initState() {
    super.initState();
    final businessService = context.read<BusinessService>();
    _typesSubscription = businessService.streamBusinessTypes().listen((types) {
      if (mounted) {
        setState(() {
          _businessTypes = types;
        });
      }
    });
  }

  @override
  void dispose() {
    _typesSubscription.cancel();
    super.dispose();
  }

  void _showEditBusinessModal(BuildContext context, BusinessService businessService, {BusinessModel? business}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => EditBusinessModal(
        business: business,
        businessService: businessService,
        businessTypes: _businessTypes, 
      ),
    );
  }

  void _navigateToProducts(BuildContext context, BusinessModel business) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => ProductManagementScreen(business: business),
    ));
  }


  @override
  Widget build(BuildContext context) {
    final businessService = context.watch<BusinessService>();
    final brandColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestión de Comercios"),
      ),
      body: StreamBuilder<List<BusinessModel>>(
        stream: businessService.streamBusinesses(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "No hay comercios registrados.\nAñade uno para comenzar.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          final businesses = snapshot.data!;

          return ListView.builder(
            itemCount: businesses.length,
            itemBuilder: (context, index) {
              final business = businesses[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                // --- CAMPO CORREGIDO ---
                color: business.isTemporarilyClosed ? Colors.grey[300] : Colors.white,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: (business.imageUrls.isNotEmpty
                            ? NetworkImage(business.imageUrls.first)
                            : const AssetImage('assets/images/logo.png'))
                        as ImageProvider,
                    onBackgroundImageError: (exception, stackTrace) {},
                  ),
                  title: Text(
                    business.name, 
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      // --- CAMPO CORREGIDO ---
                      decoration: business.isTemporarilyClosed ? TextDecoration.lineThrough : TextDecoration.none,
                    )
                  ),
                  subtitle: Text(business.businessType, style: TextStyle(color: brandColor)),
                  
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(business.isVisible ? "Visible" : "Oculto"),
                        backgroundColor: business.isVisible ? Colors.green[100] : Colors.grey[200],
                        labelStyle: TextStyle(
                          color: business.isVisible ? Colors.green[800] : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      
                      Tooltip(
                        // --- CAMPO CORREGIDO ---
                        message: business.isTemporarilyClosed ? "Negocio Cerrado (Temporal)" : "Negocio Abierto",
                        child: Switch(
                          // --- CAMPO CORREGIDO ---
                          value: !business.isTemporarilyClosed, // Invertido: el switch ON es "Abierto"
                          onChanged: (isNowOpen) {
                            // --- CAMPO CORREGIDO ---
                            businessService.updateTemporaryClosure(business.id, !isNowOpen);
                          },
                          activeThumbColor: Colors.green,
                          inactiveThumbColor: Colors.red,
                        ),
                      ),
                      
                      const SizedBox(width: 8),

                      Tooltip(
                        message: "Ver Productos",
                        child: IconButton(
                          icon: Icon(Icons.shopping_cart_outlined, color: Colors.blueGrey[600]),
                          onPressed: () => _navigateToProducts(context, business),
                        ),
                      ),
                      
                      Tooltip(
                        message: "Editar Comercio",
                        child: IconButton(
                          icon: Icon(Icons.edit, color: brandColor),
                          onPressed: () {
                            _showEditBusinessModal(
                              context, 
                              businessService,
                              business: business,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showEditBusinessModal(
            context,
            businessService,
            business: null,
          );
        },
        icon: const Icon(Icons.add_business),
        label: const Text("Nuevo Comercio"),
      ),
    );
  }
}