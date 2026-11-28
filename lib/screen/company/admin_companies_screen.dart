import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/company/my_companies_screen.dart';

/// PUPUK Administrator - company registrations by status with search (REQ-110).
class AdminCompaniesScreen extends StatefulWidget {
  const AdminCompaniesScreen({super.key});

  @override
  State<AdminCompaniesScreen> createState() => _AdminCompaniesScreenState();
}

class _AdminCompaniesScreenState extends State<AdminCompaniesScreen> {
  String _query = '';
  int _filter = 0;

  static const _filters = <(String, Set<CompanyStatus>?)>[
    ('In progress', {
      CompanyStatus.submitted,
      CompanyStatus.underReview,
      CompanyStatus.returned,
      CompanyStatus.endorsed,
      CompanyStatus.ssmProcessing,
    }),
    ('Needs action', {CompanyStatus.submitted, CompanyStatus.underReview, CompanyStatus.ssmProcessing}),
    ('Returned', {CompanyStatus.returned}),
    ('Registered', {CompanyStatus.ssmRegistered}),
    ('All', null),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final list = app.companies.search(query: _query, statuses: _filters[_filter].$2);
    return Scaffold(
      appBar: AppBar(title: const Text('Company registrations'), actions: const [AppBarActions()]),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var i = 0; i < _filters.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${_filters[i].$1} (${app.companies.search(statuses: _filters[i].$2).length})'),
                      selected: _filter == i,
                      onSelected: (_) => setState(() => _filter = i),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: deco('Search company name', prefix: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.search_off, message: 'No applications found')
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [for (final c in list) CompanyCard(company: c, showOwner: true)],
                  ),
          ),
        ],
      ),
    );
  }
}
