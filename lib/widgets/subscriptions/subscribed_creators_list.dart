import 'package:flutter/material.dart';
import 'package:pov/widgets/subscriptions/subscription_creator_item.dart';
import 'package:pov/models/creator.dart'; // Make sure to import the Creator model

class SubscribedCreatorsList extends StatefulWidget {
  final List<Creator> creators;
  final Function(Creator?)? onCreatorSelected;

  const SubscribedCreatorsList({
    super.key,
    required this.creators,
    this.onCreatorSelected,
  });

  @override
  _SubscribedCreatorsListState createState() => _SubscribedCreatorsListState();
}

class _SubscribedCreatorsListState extends State<SubscribedCreatorsList> {
  int? selectedCreatorPk;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: widget.creators.length,
        itemBuilder: (context, index) {
          final creator = widget.creators[index];
          return SubscriptionsCreatorItem(
            creator: creator,
            isSelected: selectedCreatorPk == creator.pk,
            onTap: () {
              setState(() {
                selectedCreatorPk =
                    selectedCreatorPk == creator.pk ? null : creator.pk;
              });
              if (widget.onCreatorSelected != null) {
                widget.onCreatorSelected!(selectedCreatorPk == creator.pk ? creator : null);
              }
            },
          );
        },
      ),
    );
  }
}