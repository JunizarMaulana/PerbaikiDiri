import 'package:flutter/material.dart';
import '../models/curated_link.dart';

class DetailView extends StatelessWidget {
  final CuratedLink link;

  const DetailView({super.key, required this.link});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(link.title)),
      body: Center(child: Text(link.summary)),
    );
  }
}
