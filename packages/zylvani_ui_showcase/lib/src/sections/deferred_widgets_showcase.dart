import 'package:flutter/material.dart';
import 'package:zylvani_ui/telemetry.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Showcase demos for the v0.19 widgets: service map, Gantt, pipeline,
/// waveform, month calendar, and infinite list, each with ready, loading,
/// empty, and error states.
class DeferredWidgetsShowcase extends StatefulWidget {
  const DeferredWidgetsShowcase({super.key});

  @override
  State<DeferredWidgetsShowcase> createState() =>
      _DeferredWidgetsShowcaseState();
}

class _DeferredWidgetsShowcaseState extends State<DeferredWidgetsShowcase> {
  String _chartState = 'ready';
  DateTime _month = DateTime(2026, 12);
  DateTime? _selectedDay = DateTime(2026, 12, 20);
  double _waveProgress = 0.35;
  int _listCount = 24;
  bool _loadingMore = false;

  bool get _loading => _chartState == 'loading';
  String? get _error => _chartState == 'error' ? 'Source unavailable' : null;
  bool get _empty => _chartState == 'empty';

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final samples = _empty
        ? const <double>[]
        : List<double>.generate(48, (i) => 0.25 + (i % 7) * 0.1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Maps, schedules, audio, calendars, and lists',
          style: type.heading.copyWith(color: colors.text),
        ),
        const SizedBox(height: 8),
        Text(
          'Each surface keeps its ready size while loading, empty, or error.',
          style: type.body.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final state in ['ready', 'loading', 'empty', 'error'])
              AppButton(
                label: state,
                size: AppButtonSize.sm,
                variant: _chartState == state
                    ? AppButtonVariant.primary
                    : AppButtonVariant.secondary,
                onPressed: () => setState(() => _chartState = state),
              ),
          ],
        ),
        const SizedBox(height: 16),
        AppServiceMap(
          title: 'Checkout services',
          loading: _loading,
          error: _error,
          nodes: _empty
              ? const []
              : const [
                  ZylvaniServiceNode(
                    id: 'edge',
                    label: 'edge',
                    requestsPerMinute: 420,
                    errorRate: 0.01,
                  ),
                  ZylvaniServiceNode(
                    id: 'cart',
                    label: 'cart',
                    requestsPerMinute: 180,
                    errorRate: 0.02,
                  ),
                  ZylvaniServiceNode(
                    id: 'pay',
                    label: 'pay',
                    requestsPerMinute: 90,
                    errorRate: 0.08,
                  ),
                ],
          edges: _empty
              ? const []
              : const [
                  ZylvaniServiceEdge(from: 'edge', to: 'cart'),
                  ZylvaniServiceEdge(from: 'cart', to: 'pay'),
                ],
        ),
        const SizedBox(height: 16),
        AppGanttChart(
          title: 'Release train',
          loading: _loading,
          error: _error,
          rangeStart: DateTime(2026, 12, 18),
          rangeEnd: DateTime(2026, 12, 22),
          tasks: _empty
              ? const []
              : [
                  AppGanttTask(
                    id: 'cut',
                    label: 'Cut branch',
                    start: DateTime(2026, 12, 18, 9),
                    end: DateTime(2026, 12, 19, 12),
                    progress: 1,
                  ),
                  AppGanttTask(
                    id: 'qa',
                    label: 'QA pass',
                    start: DateTime(2026, 12, 19, 13),
                    end: DateTime(2026, 12, 21, 17),
                    progress: 0.4,
                  ),
                ],
        ),
        const SizedBox(height: 16),
        AppPipelineGraph(
          title: 'Build pipeline',
          loading: _loading,
          error: _error,
          stages: _empty
              ? const []
              : const [
                  AppPipelineStage(
                    id: 'lint',
                    label: 'Lint',
                    status: AppPipelineStatus.passed,
                    detail: 'Analyzer clean',
                  ),
                  AppPipelineStage(
                    id: 'test',
                    label: 'Test',
                    status: AppPipelineStatus.running,
                    detail: 'Library suite',
                  ),
                  AppPipelineStage(
                    id: 'ship',
                    label: 'Ship',
                    status: AppPipelineStatus.queued,
                  ),
                ],
        ),
        const SizedBox(height: 16),
        AppAudioWaveform(
          title: 'Take 4',
          samples: samples,
          progress: _waveProgress,
          duration: const Duration(minutes: 2, seconds: 14),
          loading: _loading,
          error: _error,
          onSeek: (value) => setState(() => _waveProgress = value),
        ),
        const SizedBox(height: 16),
        AppMonthCalendar(
          month: _month,
          selected: _selectedDay,
          eventCounts: _empty ? const {} : const {4: 1, 20: 3},
          loading: _loading,
          error: _error,
          onSelectDay: (day) => setState(() => _selectedDay = day),
          onMonthChanged: (month) => setState(() => _month = month),
        ),
        const SizedBox(height: 16),
        AppInfiniteList(
          height: 240,
          itemExtent: 64,
          loading: _loading,
          error: _error,
          itemCount: _empty ? 0 : _listCount,
          hasMore: !_empty && _listCount < 48,
          isLoadingMore: _loadingMore,
          onLoadMore: () {
            if (_loadingMore) return;
            setState(() => _loadingMore = true);
            Future<void>.delayed(const Duration(milliseconds: 200), () {
              if (!mounted) return;
              setState(() {
                _listCount = (_listCount + 12).clamp(0, 48);
                _loadingMore = false;
              });
            });
          },
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                'Event ${index + 1}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.body.copyWith(color: colors.text),
              ),
            );
          },
        ),
      ],
    );
  }
}
