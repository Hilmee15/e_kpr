import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

void push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

/// Bottom sheet yang boleh setinggi layar, dipakai untuk semua formulir.
Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: builder,
  );
}

/// Dialog konfirmasi dengan tombol Batal dan [confirmLabel].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: Text(message, style: const TextStyle(fontSize: 13, height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          style: TextButton.styleFrom(foregroundColor: Ek.ink2),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(foregroundColor: Ek.bad),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return hasil ?? false;
}

/// Isi bottom sheet: naik mengikuti papan tuts dan bisa digulir.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(child: child),
    );
  }
}

/// Formulir berjudul di dalam bottom sheet.
class SheetForm extends StatelessWidget {
  const SheetForm({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// AppBar layar dalam aplikasi: judul satu baris, latar mengikuti halaman.
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PageAppBar(this.title, {super.key, this.actions});

  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: actions,
    );
  }
}

/// Stempel status: garis luar warna sendiri, huruf kapital.
class Stamp extends StatelessWidget {
  const Stamp(this.text, {super.key, this.color = Ek.ink2});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.4),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color,
        ),
      ),
    );
  }
}

/// Pilihan berbentuk pil. Area sentuhnya 44 px tinggi; pilnya lebih tipis.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Ek.pink : Ek.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? Ek.pink : Ek.line, width: 1.2),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Ek.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol utama selebar tempatnya.
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, this.onTap, this.outlined = false});

  final String label;
  final VoidCallback? onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final isi = Text(label, textAlign: TextAlign.center);
    const tinggi = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, 50)),
    );
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(style: tinggi, onPressed: onTap, child: isi)
          : FilledButton(style: tinggi, onPressed: onTap, child: isi),
    );
  }
}

/// Tombol pill seukuran isinya untuk aksi di dalam kartu.
class ActionPill extends StatelessWidget {
  const ActionPill(
    this.label, {
    super.key,
    this.icon,
    this.onTap,
    this.outlined = false,
    this.danger = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool outlined;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    const style = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      textStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
      ),
    );
    if (danger || outlined) {
      return OutlinedButton(
        style: style.copyWith(
          foregroundColor: danger ? const WidgetStatePropertyAll(Ek.bad) : null,
          side: WidgetStatePropertyAll(
            BorderSide(color: danger ? Ek.bad : Ek.line),
          ),
        ),
        onPressed: onTap,
        child: isi,
      );
    }
    return FilledButton(style: style, onPressed: onTap, child: isi);
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // Jarak tegak 13 px membuat judul dan aksinya sama-sama setinggi 44 px,
    // yaitu area sentuh minimum, tanpa perlu meregangkan baris.
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 2, top: 13, bottom: 13),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
                child: Text(
                  action!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ek.pinkInk,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CardX extends StatelessWidget {
  const CardX({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Warna garis tepi. Default warna garis biasa.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Ek.surface,
        borderRadius: BorderRadius.circular(Ek.radius),
        border: Border.all(color: borderColor ?? Ek.line),
      ),
      child: child,
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboard,
    this.obscure = false,
    this.error,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboard;
  final bool obscure;
  final String? error;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: Ek.ink2,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Ek.ink,
          ),
          decoration: InputDecoration(hintText: hint, errorText: error),
        ),
      ],
    );
  }
}

/// Kolom pencarian dan tulis pesan berbentuk pill.
InputDecoration pillField({String? hint, Widget? icon}) => InputDecoration(
  hintText: hint,
  prefixIcon: icon,
  enabledBorder: OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(999)),
    borderSide: const BorderSide(color: Ek.line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(999)),
    borderSide: const BorderSide(color: Ek.pink, width: 1.4),
  ),
);

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return CardX(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: Ek.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.symmetric(vertical: 28),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: Ek.ink2, height: 1.5),
      ),
    );
  }
}

/// Tanda bahwa isi di sekitarnya masih data contoh, bukan data sebenarnya.
class SampleDataNote extends StatelessWidget {
  const SampleDataNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 14, color: Ek.ink2),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, color: Ek.ink2, height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// Ikon dalam kotak kecil. [count] menampilkan lencana angka di sudutnya.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = Ek.pink,
    this.bg = Ek.pinkSoft,
    this.count,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        if (count != null && count! > 0)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Ek.bad,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                count! > 9 ? '9+' : '$count',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Satu masukan angka bebas dengan judul di kiri atas dan nilai efektif di
/// kanan atas; hasil mengikuti ketikan tanpa tombol. Dipakai kalkulator dan
/// cek kelayakan.
class FieldGroup extends StatelessWidget {
  const FieldGroup({
    super.key,
    required this.title,
    required this.controller,
    required this.headerValue,
    required this.onChanged,
    this.error,
    this.prefix,
    this.suffix,
    this.decimal = false,
  });

  final String title;
  final TextEditingController controller;
  final String headerValue;
  final ValueChanged<String> onChanged;
  final String? error;
  final String? prefix;
  final String? suffix;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: Ek.ink2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                headerValue,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Ek.pinkInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: decimal
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.number,
            inputFormatters: [
              decimal
                  ? FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))
                  : FilteringTextInputFormatter.digitsOnly,
            ],
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Ek.ink,
            ),
            onChanged: onChanged,
            decoration: InputDecoration(
              errorText: error,
              prefixText: prefix,
              suffixText: suffix,
            ),
          ),
        ],
      ),
    );
  }
}
