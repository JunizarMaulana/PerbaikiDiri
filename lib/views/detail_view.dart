import 'package:flutter/material.dart';
import '../models/curated_link.dart';
import 'link_detail_page.dart';

class DetailView extends StatelessWidget {
  final CuratedLink link;

  const DetailView({super.key, required this.link});

  @override
  Widget build(BuildContext context) {
    return LinkDetailPage(link: link);
  }
}
