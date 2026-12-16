import 'package:flutter/material.dart';
import '../models/curated_link.dart';
class AddEditLinkView extends StatelessWidget {
  final CuratedLink? linkToEdit;
  const AddEditLinkView({super.key, this.linkToEdit});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Add/Edit Link View')));
  }
}
