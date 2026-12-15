import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Powered by DevInDays": the whole line opens devindays.com.
class PoweredByDevInDays extends StatelessWidget {
  const PoweredByDevInDays({super.key});

  static final _site = Uri.parse('https://www.devindays.com');

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xFF9CA3AF);
    return Semantics(
      link: true,
      label: 'Powered by DevInDays, opens devindays.com',
      child: InkWell(
        key: const Key('powered_by_devindays'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => launchUrl(_site, mode: LaunchMode.externalApplication),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: Text.rich(
              TextSpan(
                style: GoogleFonts.figtree(fontSize: 13, color: muted),
                children: [
                  const TextSpan(text: 'Powered by '),
                  TextSpan(
                    text: 'DevInDays',
                    style: GoogleFonts.figtree(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
