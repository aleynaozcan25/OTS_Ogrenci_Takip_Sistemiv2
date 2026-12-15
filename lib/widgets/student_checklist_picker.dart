import 'package:material_ui/material_ui.dart';
import '../data/curriculum.dart';
import '../models/models.dart';

class StudentChecklistPicker extends StatefulWidget {
  final List<Ogrenci> students;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;

  const StudentChecklistPicker({
    super.key,
    required this.students,
    required this.selectedIds,
    required this.onChanged,
  });

  @override
  State<StudentChecklistPicker> createState() => _StudentChecklistPickerState();
}

class _StudentChecklistPickerState extends State<StudentChecklistPicker> {
  String _sinifFilter = 'Tümü';

  List<Ogrenci> get _filteredStudents {
    if (_sinifFilter == 'Tümü') return widget.students;
    return widget.students.where((s) => s.sinif == _sinifFilter).toList();
  }

  void _toggleAll(bool? value) {
    final next = Set<int>.from(widget.selectedIds);
    final ids = _filteredStudents.map((s) => s.id);
    if (value == true) {
      next.addAll(ids);
    } else {
      next.removeAll(ids);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredStudents;
    final selectedInFilter =
        filtered.where((s) => widget.selectedIds.contains(s.id)).length;
    final allSelected =
        filtered.isNotEmpty && selectedInFilter == filtered.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final filter in ['Tümü', ...CurriculumData.siniflar])
              ChoiceChip(
                label: Text(filter),
                selected: _sinifFilter == filter,
                onSelected: (_) => setState(() => _sinifFilter = filter),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Checkbox(
              value: allSelected,
              onChanged: filtered.isEmpty ? null : _toggleAll,
            ),
            Text(
              'Tümünü Seç (${widget.selectedIds.length} işaretli)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        Container(
          constraints: const BoxConstraints(maxHeight: 200),
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('Bu filtrede öğrenci yok.')),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final s = filtered[index];
                    final checked = widget.selectedIds.contains(s.id);
                    return CheckboxListTile(
                      dense: true,
                      value: checked,
                      title: Text('${s.ogrenciNo} - ${s.fullName}'),
                      subtitle: Text(s.sinif),
                      onChanged: (val) {
                        final next = Set<int>.from(widget.selectedIds);
                        if (val == true) {
                          next.add(s.id);
                        } else {
                          next.remove(s.id);
                        }
                        widget.onChanged(next);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
