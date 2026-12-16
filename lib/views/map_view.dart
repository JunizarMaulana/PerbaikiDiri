import 'package:flutter/material.dart';
import '../models/curated_link.dart';

class EventMapView extends StatelessWidget {
  final List<CuratedLink>? links;

  const EventMapView({super.key, this.links});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peta Event & Workshop')),
      body: const Center(child: Text('Map View Placeholder')),
    );
  }
}
