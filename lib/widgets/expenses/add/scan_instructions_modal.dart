import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:influx/theme.dart';

import 'instructions_row.dart';

class ScanInstructionsModal extends StatelessWidget {
  const ScanInstructionsModal({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      color: AppColors.containerBorder,
      width: 1,
    );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Scansione dello scontrino',
            style: AppTypography.containerTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          Column(
            spacing: 0,
            children: [
              InstructionRow(
                icon: LucideIcons.file_check,
                title: 'Scontrino integro',
                subtitle:
                'Assicurati che non sia stropicciato o piegato.',
                customBorderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                border: Border(
                  top: borderSide,
                  left: borderSide,
                  right: borderSide,
                  bottom: BorderSide.none,
                ),
              ),
              InstructionRow(
                icon: LucideIcons.ruler,
                title: 'Lunghezza contenuta',
                subtitle:
                'Scontrini troppo lunghi potrebbero non venire letti correttamente.',
                customBorderRadius: BorderRadius.zero,
                border: Border(
                  top: borderSide,
                  left: borderSide,
                  right: borderSide,
                  bottom: BorderSide.none,
                ),
              ),
              InstructionRow(
                icon: LucideIcons.sun,
                title: 'Buona illuminazione',
                subtitle:
                'Inquadra lo scontrino in un ambiente ben illuminato.',
                customBorderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
                border: Border(
                  top: borderSide,
                  left: borderSide,
                  right: borderSide,
                  bottom: borderSide,
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Ho capito',
                style: AppTypography.containerTitle.copyWith(
                  color: AppColors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}