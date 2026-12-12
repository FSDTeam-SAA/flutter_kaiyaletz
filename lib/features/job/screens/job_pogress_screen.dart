import 'package:flutter/widgets.dart';
import 'package:flutter_kaiyaletz/core/common/widgets/app_dialog.dart';
import 'package:flutter_kaiyaletz/core/common/widgets/widgets.dart';
import 'package:flutter_kaiyaletz/core/utils/app_snackbar.dart';
import 'package:flutter_kaiyaletz/core/utils/d_print.dart';
import 'package:flutter_kaiyaletz/features/job/controller/job_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/proposal_view.dart';
import 'job_steps_screen.dart';

class JobPogressScreen extends ConsumerWidget {
  const JobPogressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    DPrint.log("JobPogressScreen");

    final currentStep = ref.watch(
      jobProvider.select((s) => s.currentStep ?? 1),
    );
    final jobStepTitle = ref.watch(jobProvider.select((s) => s.jobStepTitle));
    final hasNext = currentStep < jobStepNames.length;

    return AppScaffold(
      header: AppHeader(title: jobStepTitle),
      body: SingleChildScrollView(
        child: Column(
          children: [
            StepProgressBar(
              currentStep: currentStep,
              onStepTap: (step) =>
                  ref.read(jobProvider.notifier).goToStep(step),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey(currentStep),
                child: jobStepWidgets[currentStep - 1],
              ),
            ),
          ],
        ),
      ),
      bottomBar: BottomActionBar(
        label: hasNext
            ? "Continue to ${jobStepNames[currentStep]}"
            : "Download",
        onAsyncPressed: hasNext
            ? () async {
                if (currentStep == 5 && !await _confirmLayout(context, ref)) {
                  return;
                }
                await ref.read(jobProvider.notifier).continueStep();
              }
            : () async {
                final state = ref.read(jobProvider);
                final proposal = state.proposal;
                final jobId = state.singleJob?.id;
                if (proposal == null || jobId == null) {
                  AppSnackbar.warning('The proposal is still being prepared');
                  return;
                }
                await showProposalDownloadSheet(
                  context,
                  ref,
                  jobId: jobId,
                  proposal: proposal,
                );
              },
      ),
    );
  }
}

/// AI Layout → Continue while the layout still has errors: asks first, since
/// they can also be fixed by moving cabinets in Design.
Future<bool> _confirmLayout(BuildContext context, WidgetRef ref) async {
  final errors =
      ref.read(jobProvider).layout?.checks.where((c) => c.isError).length ?? 0;
  if (errors == 0) return true;
  return AppDialogs.confirm(
    context,
    title: errors == 1 ? '1 problem left' : '$errors problems left',
    message:
        'You can fix ${errors == 1 ? 'it' : 'them'} in Design by moving '
        'cabinets, or try another arrangement here.',
    cancelLabel: 'Stay here',
    confirmLabel: 'Continue',
  );
}
