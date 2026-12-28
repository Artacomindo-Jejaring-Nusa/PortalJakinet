import 'package:flutter/material.dart';

const portalInk = Color(0xff13213d);
const portalMuted = Color(0xff566782);
const portalLine = Color(0xffe3e9f2);
const portalBackground = Color(0xfff5f7fb);
const portalHeading = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.bold,
  color: portalInk,
);
Color portalTint(BuildContext context) =>
    Theme.of(context).colorScheme.primary == const Color(0xffc52132)
    ? const Color(0xfffff0ed)
    : const Color(0xffeaf2ff);

class PortalPanel extends StatelessWidget {
  const PortalPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: portalLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class PortalBadge extends StatelessWidget {
  const PortalBadge(this.text, {super.key, this.foreground, this.background});
  final String text;
  final Color? foreground, background;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: background ?? portalTint(context),
      borderRadius: BorderRadius.circular(30),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 5),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.bold,
        color: foreground ?? Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

ButtonStyle portalButton(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: Theme.of(context).colorScheme.primary,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(50),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  textStyle: Theme.of(
    context,
  ).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.bold),
);
