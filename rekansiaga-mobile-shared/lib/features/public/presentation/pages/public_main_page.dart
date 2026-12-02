import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../reports/presentation/pages/submit_report_page.dart';
import 'public_donation_page.dart';
import 'public_home_page.dart';
import 'public_information_page.dart';
import 'peta_bencana_page.dart';

class PublicMainPage extends StatefulWidget {
  const PublicMainPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<PublicMainPage> createState() => _PublicMainPageState();
}

class _PublicMainPageState extends State<PublicMainPage> {
  int _selectedIndex = 0;
  bool _mapPageOpened = false;
  bool _reportPageOpened = false;
  final _selectedIndexListenable = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab;
    _mapPageOpened = widget.initialTab == 2;
    _reportPageOpened = widget.initialTab == 3;
    _selectedIndexListenable.value = widget.initialTab;
  }

  late final List<Widget> _pages = [
    PublicHomePage(
      onOpenMap: () => _selectTab(2),
      onOpenReport: () => _selectTab(3),
      onOpenEmergency: _openEmergency,
      onOpenMonitoring: _openMonitoring,
      onOpenInformation: () => _selectTab(1),
    ),
    PublicInformationPage(
      onOpenMap: () => _selectTab(2),
      onOpenEmergency: _openEmergency,
      onOpenMonitoring: _openMonitoring,
    ),
    ValueListenableBuilder<int>(
      valueListenable: _selectedIndexListenable,
      builder: (context, selectedIndex, child) {
        if (!_mapPageOpened) return const SizedBox.shrink();
        return TickerMode(
          enabled: selectedIndex == 2,
          child: PetaBencanaPage(onEmergencyTap: _openEmergency),
        );
      },
    ),
    ValueListenableBuilder<int>(
      valueListenable: _selectedIndexListenable,
      builder: (context, selectedIndex, child) {
        if (!_reportPageOpened) return const SizedBox.shrink();
        return TickerMode(
          enabled: selectedIndex == 3,
          child: SubmitReportPage(
            onSubmitted: () {
              _selectTab(0);
            },
          ),
        );
      },
    ),
    const PublicDonationPage(),
  ];

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Beranda'),
    NavigationDestination(
      icon: Icon(Icons.article_outlined),
      label: 'Informasi',
    ),
    NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Peta'),
    NavigationDestination(icon: Icon(Icons.note_add_outlined), label: 'Lapor'),
    NavigationDestination(
      icon: Icon(Icons.volunteer_activism_outlined),
      label: 'Donasi',
    ),
  ];

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 2) {
        _mapPageOpened = true;
      }
      if (index == 3) {
        _reportPageOpened = true;
      }
    });
    _selectedIndexListenable.value = index;
  }

  @override
  void dispose() {
    _selectedIndexListenable.dispose();
    super.dispose();
  }

  void _openEmergency() {
    context.push('/sos');
  }

  void _openMonitoring() {
    context.push(
      '/pemantauan',
      extra: () {
        context.pop();
        _selectTab(2);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        destinations: _destinations,
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: _selectTab,
      ),
    );
  }
}
