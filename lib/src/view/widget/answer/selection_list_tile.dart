import 'package:flutter/material.dart';

class SelectionListTile extends StatelessWidget {
  final String text;
  final Function() onTap;
  final bool isSelected;
  final bool inMutuallyExclusiveGroup;

  const SelectionListTile({
    Key? key,
    required this.text,
    required this.onTap,
    this.isSelected = false,
    this.inMutuallyExclusiveGroup = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          child: Semantics(
            checked: isSelected,
            inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
            child: ListTile(
              internalAddSemanticForOnTap: false,
              title: Text(
                text,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Theme.of(context).textTheme.headlineSmall?.color,
                ),
              ),
              trailing: isSelected
                  ? Icon(
                      Icons.check,
                      size: 32,
                      color: Theme.of(context).primaryColor,
                    )
                  : const SizedBox.square(dimension: 32),
              onTap: onTap,
            ),
          ),
        ),
        const Divider(color: Colors.grey),
      ],
    );
  }
}
