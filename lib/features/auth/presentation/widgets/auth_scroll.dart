import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/app_icon.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/ui/parts.dart';

/// The page of everything before the app: the language on top, the content
/// under it, and the main button at the foot. Scrolls when the keyboard is up.
class AuthScroll extends StatelessWidget {
  const AuthScroll({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Ground(
    child: SafeArea(
      child: LayoutBuilder(
        builder: (_, box) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(28, 10, 28, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 30),
            child: IntrinsicHeight(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: LangPick(),
                    ),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// HAJJ 360
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: 'HAJJ ',
      children: [
        TextSpan(
          text: '360',
          style: TextStyle(
            fontWeight: size > 20 ? FontWeight.w200 : FontWeight.w300,
            color: AppColors.skyPale,
          ),
        ),
      ],
    ),
    textDirection: TextDirection.ltr,
    style: figure(
      size,
      weight: w600,
      color: AppColors.bright,
    ).copyWith(letterSpacing: size * .07),
  );
}

/// What went wrong, in one line under the fields. Opens and closes softly.
class AuthFeedback extends StatelessWidget {
  const AuthFeedback({super.key, required this.text, required this.isError});

  final String? text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.redSoft : AppColors.skyPale;
    return AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: kEase,
      alignment: Alignment.topCenter,
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Reveal(
                key: ValueKey(text),
                dy: 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(isError ? 'issue' : 'info', size: 22, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        text!,
                        style: type(15, line: 22, color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
