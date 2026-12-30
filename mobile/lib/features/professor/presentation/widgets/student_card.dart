import 'package:flutter/material.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../domain/models/student_model.dart';
import 'status_tone.dart';

class StudentCard extends StatelessWidget {
  final StudentModel student;
  final VoidCallback? onTap;

  const StudentCard({super.key, required this.student, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final membershipColor = statusTone(
      context,
      student.membershipType == MembershipType.premium
          ? Colors.amber
          : Colors.blue,
    );

    return GlassListRow(
      leading: GlassListAvatarBlock(initials: student.initials),
      title: student.name,
      subtitles: [student.email, ?student.phone],
      status: Text(
        student.membershipTypeDisplayName,
        style: theme.textTheme.bodySmall?.copyWith(
          color: membershipColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: onTap,
    );
  }
}
