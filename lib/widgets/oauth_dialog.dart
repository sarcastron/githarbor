import 'package:flutter/material.dart';
import 'package:harbor/services/auth_service.dart';
import 'package:harbor/theme/app_theme.dart';

class OAuthDialog extends StatefulWidget {
  const OAuthDialog({super.key});

  @override
  State<OAuthDialog> createState() => _OAuthDialogState();
}

class _OAuthDialogState extends State<OAuthDialog> {
  OAuthStep _step = OAuthStep.idle;
  String? _error;
  bool _isLoading = false;

  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _startOAuthFlow();
  }

  Future<void> _startOAuthFlow() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await _authService.startOAuthFlow(
      onStepChanged: (step) {
        if (mounted) {
          setState(() {
            _step = step;
          });
        }
      },
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result.error != null) {
          _error = result.error;
          _step = OAuthStep.error;
        }
      });

      if (result.accessToken.isNotEmpty) {
        Navigator.of(context).pop(result.accessToken);
      }
    }
  }

  @override
  void dispose() {
    _authService.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add GitHub Account',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'You\'ll be redirected to GitHub in your browser to authorize Harbor. '
              'No passwords are stored — only an OAuth token in your OS keychain.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            _buildStepList(),
            const SizedBox(height: 20),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.redBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.red),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: AppColors.red),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textMuted,
                  ),
                  child: const Text('Cancel'),
                ),
                if (_step == OAuthStep.error) const SizedBox(width: 8),
                if (_step == OAuthStep.error)
                  TextButton(
                    onPressed: _isLoading ? null : _startOAuthFlow,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accentBlue,
                    ),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepList() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          _buildStep(
            number: 1,
            label: 'Starting local callback server',
            detail: _step == OAuthStep.startingServer
                ? 'on localhost:${_authService.port ?? "..."}'
                : null,
            status: _getStepStatus(1),
          ),
          _buildStep(
            number: 2,
            label: 'Browser opened',
            detail: 'Authorize Harbor on GitHub',
            status: _getStepStatus(2),
          ),
          _buildStep(
            number: 3,
            label: 'Waiting for callback',
            detail: 'Complete auth in your browser',
            status: _getStepStatus(3),
          ),
          _buildStep(
            number: 4,
            label: 'Exchange code for token',
            detail: 'Store in keychain',
            status: _getStepStatus(4),
          ),
        ],
      ),
    );
  }

  OAuthStepStatus _getStepStatus(int step) {
    const stepOrder = [
      OAuthStep.idle,
      OAuthStep.startingServer,
      OAuthStep.waitingForBrowser,
      OAuthStep.waitingForCallback,
      OAuthStep.exchangingToken,
      OAuthStep.completed,
    ];

    final currentIndex = stepOrder.indexOf(_step);
    final stepIndex = step;

    if (_step == OAuthStep.error) {
      return OAuthStepStatus.error;
    }

    if (currentIndex > stepIndex) {
      return OAuthStepStatus.done;
    } else if (currentIndex == stepIndex) {
      return OAuthStepStatus.active;
    } else {
      return OAuthStepStatus.waiting;
    }
  }

  Widget _buildStep({
    required int number,
    required String label,
    String? detail,
    required OAuthStepStatus status,
  }) {
    final isLast = number == 4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepIndicator(number, status),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: status == OAuthStepStatus.waiting
                          ? AppColors.textMuted
                          : AppColors.text,
                      fontWeight: status == OAuthStepStatus.active
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  if (detail != null && status == OAuthStepStatus.active)
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Container(
              width: 2,
              height: 16,
              color: status == OAuthStepStatus.done
                  ? AppColors.accentGreen
                  : AppColors.border,
            ),
          ),
      ],
    );
  }

  Widget _buildStepIndicator(int number, OAuthStepStatus status) {
    switch (status) {
      case OAuthStepStatus.done:
        return Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppColors.accentGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, size: 12, color: Colors.white),
        );
      case OAuthStepStatus.active:
        return Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppColors.accentBlue,
            shape: BoxShape.circle,
          ),
          child: const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        );
      case OAuthStepStatus.waiting:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.surface3,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.textSubtle,
              ),
            ),
          ),
        );
      case OAuthStepStatus.error:
        return Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppColors.red,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close, size: 12, color: Colors.white),
        );
    }
  }
}

enum OAuthStepStatus { done, active, waiting, error }
