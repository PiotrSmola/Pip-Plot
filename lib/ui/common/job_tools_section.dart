// Expandable "Useful tools" section listing the tools that suit one kind of
// work, split into home garden and small field when both apply.
import 'package:material_ui/material_ui.dart';

import 'job_tools.dart';
import 'localized.dart';

class JobToolsSection extends StatelessWidget {
  const JobToolsSection({required this.tools, super.key});

  final JobTools tools;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final split = tools.field.isNotEmpty;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 4),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: ExcludeSemantics(
        child: Icon(
          Icons.handyman_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(t.usefulTools),
      children: [
        if (split) _ToolGroupHeading(t.toolsHomeGarden),
        for (final tool in tools.garden) _ToolRow(tool),
        if (split) ...[
          _ToolGroupHeading(t.toolsSmallField),
          for (final tool in tools.field) _ToolRow(tool),
        ],
      ],
    );
  }
}

class _ToolGroupHeading extends StatelessWidget {
  const _ToolGroupHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

class _ToolRow extends StatelessWidget {
  const _ToolRow(this.tool);

  final GardenTool tool;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                tool.category.icon,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    toolName(tool, context.t),
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(toolUse(tool, context.t), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
