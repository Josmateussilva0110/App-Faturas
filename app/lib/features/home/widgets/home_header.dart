import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/avatar_circle.dart';

/// Topo da Home: avatar, o primeiro nome e a data de hoje como título.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.name, required this.today});

  final String name;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final firstName = name.trim().split(' ').first;

    return Row(
      children: [
        AvatarCircle(label: name, size: 44),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // O título é a data, não uma saudação: diz em que dia o total
              // abaixo foi calculado. O nome fica na linha menor, só para a
              // conta ser reconhecível.
              if (firstName.isNotEmpty) ...[
                Text(firstName, overflow: TextOverflow.ellipsis, style: context.text.caption),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                formatDayLabel(today),
                overflow: TextOverflow.ellipsis,
                style: context.text.label.copyWith(fontSize: 17),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
