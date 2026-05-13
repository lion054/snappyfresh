import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:snappyfresh/app_theme.dart';

class WhatsAppSupportFAB extends StatefulWidget {
  const WhatsAppSupportFAB({super.key});

  @override
  State<WhatsAppSupportFAB> createState() => _WhatsAppSupportFABState();
}

class _WhatsAppSupportFABState extends State<WhatsAppSupportFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  int _cycleCount = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _pulseController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _cycleCount++;
        if (_cycleCount < 3) {
          _pulseController.reverse();
        }
      } else if (status == AnimationStatus.dismissed && _cycleCount < 3) {
        _pulseController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _pulseController.forward();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _openWhatsApp() async {
    HapticFeedback.lightImpact();
    const message = 'Hi SnappyFresh! I have a question.';
    final encoded = Uri.encodeComponent(message);
    final uri = Uri.parse('https://wa.me/263782978460?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: GestureDetector(
        onTap: _openWhatsApp,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.whatsAppGreen,
            shape: BoxShape.circle,
            boxShadow: AppColors.coloredShadow(AppColors.whatsAppGreen),
          ),
          child: const Icon(
            Icons.chat_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}
