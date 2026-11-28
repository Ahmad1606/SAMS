import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/company/company_detail_screen.dart';
import 'package:sams/screen/company/register_company_screen.dart';

/// Student / staff companies list (REQ-103, REQ-107).
class MyCompaniesScreen extends StatelessWidget {
  const MyCompaniesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final companies = app.companies.companiesOf(app.me.id);
    return Scaffold(
      appBar: AppBar(title: const Text('My companies'), actions: const [AppBarActions()]),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_business),
        label: const Text('Register a new company'),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterCompanyScreen())),
      ),
      body: companies.isEmpty
          ? const EmptyState(
              icon: Icons.apartment_outlined,
              message: 'You have not registered a company yet.\nRegister with PUPUK in three steps.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              children: [for (final c in companies) CompanyCard(company: c)],
            ),
    );
  }
}

class CompanyCard extends StatelessWidget {
  final Company company;
  final bool showOwner;
  const CompanyCard({super.key, required this.company, this.showOwner = false});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final c = company;
    final owner = app.userById(c.ownerId);
    return Panel(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CompanyDetailScreen(companyId: c.id))),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: companyStatusColor(c.status).withOpacity(0.15),
            child: Icon(Icons.apartment, color: companyStatusColor(c.status)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  showOwner
                      ? '${owner?.name ?? c.ownerId}  |  ${fmtDate(c.submittedAt)}'
                      : '${c.type}  |  ${c.category}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                if (c.ssmNumber != null)
                  Text('SSM ${c.ssmNumber}', style: const TextStyle(fontSize: 12, color: AppColors.success)),
              ],
            ),
          ),
          StatusChip(c.status.label, companyStatusColor(c.status)),
        ],
      ),
    );
  }
}
