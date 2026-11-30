import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/support/controller/support_controller.dart';
import 'package:agremate_admin/modules/support/model/support_faq.dart';
import '../../../core/utils/responsive.dart';

class SupportView extends StatelessWidget {
  const SupportView({super.key});

  @override
  Widget build(BuildContext context) {
    final sc = Get.find<SupportController>();

    return Obx(() {
      return SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.isMobile(context) ? 14 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(builder: (context, c) {
              final cards = [
                const _ContactCard(
                  icon: Icons.email_outlined,
                  title: 'Email',
                  value: 'contact@agremate.com',
                ),
                const _ContactCard(
                  icon: Icons.phone_outlined,
                  title: 'Phone',
                  value: '+91 9876543210',
                ),
                const _ContactCard(
                  icon: Icons.location_on_outlined,
                  title: 'Address',
                  value: 'Mumbai, Maharashtra, India',
                ),
              ];
              if (c.maxWidth < 600) {
                return Column(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      SizedBox(width: double.infinity, child: cards[i]),
                      if (i < cards.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 16),
                  Expanded(child: cards[1]),
                  const SizedBox(width: 16),
                  Expanded(child: cards[2]),
                ],
              );
            }),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('Frequently Asked Questions', style: AppTheme.heading2),
                ),
                const SizedBox(width: 12),
                if (sc.isSuperAdmin)
                  ElevatedButton.icon(
                    onPressed: () => _showFaqDialog(context, sc),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Question'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandSteelBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const _FaqSearch(),
            const SizedBox(height: 12),
            _categoryChips(sc),
            const SizedBox(height: 16),
            if (sc.isFaqsLoading.value)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (sc.faqError.value.isNotEmpty)
              Text(sc.faqError.value, style: AppTheme.bodyText)
            else if (sc.visibleFaqs.isEmpty)
              Text('No questions found.', style: AppTheme.bodyText)
            else
              ...sc.visibleFaqs.map((faq) => _faqTile(context, sc, faq)),
          ],
        ),
      );
    });
  }
  Widget _categoryChips(SupportController sc) {
    final chips = ['All', ...sc.categories];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: chips.map((name) {
        final selected = sc.selectedCategory.value == name;
        return ChoiceChip(
          label: Text(name),
          selected: selected,
          selectedColor: AppTheme.brandPaleSky,
          labelStyle: TextStyle(
            color: selected ? AppTheme.brandSteelBlue : AppTheme.textMuted,
            fontWeight: FontWeight.w600,
          ),
          side: BorderSide(
            color: selected ? AppTheme.brandSteelBlue : AppTheme.border,
          ),
          onSelected: (_) => sc.selectedCategory.value = name,
        );
      }).toList(),
    );
  }

  Widget? _faqSubtitle(SupportFaq faq) {
    final parts = <String>[];
    if (faq.category.isNotEmpty) parts.add(faq.category);
    if (faq.createdDate != null) {
      parts.add('Created ${DateFormat('d MMM yyyy').format(faq.createdDate!.toLocal())}');
    }
    if (parts.isEmpty) return null;
    return Text(parts.join(' · '), style: AppTheme.caption);
  }

  Widget _faqTile(BuildContext context, SupportController sc, SupportFaq faq) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppTheme.brandSteelBlue, width: 1.5),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppTheme.border, width: 1.0),
          ),
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          iconColor: AppTheme.brandSteelBlue,
          collapsedIconColor: AppTheme.textMuted,
          title: Text(faq.question, style: AppTheme.heading3.copyWith(fontSize: 14)),
          subtitle: _faqSubtitle(faq),
          trailing: sc.isSuperAdmin
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      faq.isActive ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: faq.isActive ? AppTheme.brandSteelBlue : AppTheme.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.expand_more, color: AppTheme.textMuted),
                  ],
                )
              : null,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(faq.answer, style: AppTheme.bodyText),
            ),
            if (sc.isSuperAdmin) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => sc.toggleFaq(faq),
                    child: Text(faq.isActive ? 'Hide' : 'Show'),
                  ),
                  TextButton(
                    onPressed: () => _showFaqDialog(context, sc, faq: faq),
                    child: const Text('Edit'),
                  ),
                  TextButton(
                    onPressed: () => _confirmDelete(context, sc, faq),
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: AppTheme.brandRed),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFaqDialog(BuildContext context, SupportController sc, {SupportFaq? faq}) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => _FaqFormDialog(sc: sc, faq: faq),
    );
  }

  void _confirmDelete(BuildContext context, SupportController sc, SupportFaq faq) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete FAQ'),
        content: const Text('This question will be deleted permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              sc.deleteFaq(faq);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.brandRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _FaqFormDialog extends StatefulWidget {
  const _FaqFormDialog({required this.sc, this.faq});

  final SupportController sc;
  final SupportFaq? faq;

  @override
  State<_FaqFormDialog> createState() => _FaqFormDialogState();
}

class _FaqFormDialogState extends State<_FaqFormDialog> {
  late final TextEditingController _question;
  late final TextEditingController _answer;
  late final TextEditingController _category;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _question = TextEditingController(text: widget.faq?.question ?? '');
    _answer = TextEditingController(text: widget.faq?.answer ?? '');
    _category = TextEditingController(text: widget.faq?.category ?? '');
  }

  @override
  void dispose() {
    _question.dispose();
    _answer.dispose();
    _category.dispose();
    super.dispose();
  }

  InputDecoration _box(String hint) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppTheme.border),
    );
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppTheme.brandSteelBlue, width: 1.5),
      ),
    );
  }

  Future<void> _save() async {
    final question = _question.text.trim();
    final answer = _answer.text.trim();
    if (question.isEmpty || answer.isEmpty) {
      setState(() => _error = 'Enter both the question and the answer.');
      return;
    }
    setState(() => _error = '');
    final faq = widget.faq;
    final ok = faq == null
        ? await widget.sc.createFaq(
            question: question,
            answer: answer,
            category: _category.text.trim(),
          )
        : await widget.sc.updateFaq(
            SupportFaq(
              id: faq.id,
              question: question,
              answer: answer,
              category: _category.text.trim(),
              displayOrder: faq.displayOrder,
              isActive: faq.isActive,
            ),
          );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final adding = widget.faq == null;
    final chips = widget.sc.categories;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.brandPaleSky,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.help_outline_rounded, color: AppTheme.brandSteelBlue, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      adding ? 'Add question' : 'Edit question',
                      style: AppTheme.heading3,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Write a short question and the answer tenants will see.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              const Text('Question', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 6),
              TextField(
                controller: _question,
                style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                decoration: _box('How do I pay my rent?'),
              ),
              const SizedBox(height: 14),
              const Text('Answer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 6),
              TextField(
                controller: _answer,
                minLines: 3,
                maxLines: 5,
                style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary, height: 1.4),
                decoration: _box('Write a clear answer'),
              ),
              const SizedBox(height: 14),
              const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 6),
              TextField(
                controller: _category,
                style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                decoration: _box('Payments, Agreement, Support'),
              ),
              if (chips.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: chips.map((name) {
                    final selected = _category.text.trim().toLowerCase() == name.toLowerCase();
                    return InkWell(
                      onTap: () => setState(() => _category.text = name),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.brandSteelBlue : AppTheme.brandPaleSky,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppTheme.brandSteelBlue,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_error, style: const TextStyle(fontSize: 12, color: AppTheme.brandRed)),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: widget.sc.isSavingFaq.value ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandSteelBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(adding ? 'Add question' : 'Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqSearch extends StatefulWidget {
  const _FaqSearch();

  @override
  State<_FaqSearch> createState() => _FaqSearchState();
}

class _FaqSearchState extends State<_FaqSearch> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = Get.find<SupportController>();
    return TextField(
      controller: _controller,
      onChanged: (value) => sc.faqQuery.value = value,
      decoration: InputDecoration(
        hintText: 'Search questions',
        prefixIcon: const Icon(Icons.search, color: AppTheme.brandSteelBlue),
        filled: true,
        fillColor: AppTheme.brandWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _ContactCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandSteelBlue.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.brandPaleSky,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.brandSteelBlue, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.caption.copyWith(
                    color: AppTheme.brandSteelBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppTheme.heading3.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
