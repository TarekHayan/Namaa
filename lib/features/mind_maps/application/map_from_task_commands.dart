import 'dart:math';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../domain/map_connection.dart';
import '../domain/map_layout.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_repository.dart';
import 'map_task_link_port.dart';

/// «تحويل لخريطة ذهنية»: builds a new map from one of the user's Tasks. The
/// central idea is the Task (linked to it) and every checklist step becomes a
/// task idea under it (owner, 2026-12-13), in the step order, linked to that
/// step. A Task made from a map keeps its tree: a group is a branch holding
/// the steps under it, and a note stays a note beside its owner. The map is
/// marked as sharing its steps with the Task, so both stay in line. The whole
/// map is one local write, already arranged in the map's layout.
final class MapFromTaskCommands {
  MapFromTaskCommands({
    required MapRepository repository,
    required MapTaskLinkPort tasks,
    required CloudSessionPort session,
    DateTime Function()? nowUtc,
    String Function()? nextId,
  }) : _repository = repository,
       _tasks = tasks,
       _session = session,
       _nowUtc = nowUtc ?? DateTime.now,
       _nextId = nextId ?? _uuid;

  final MapRepository _repository;
  final MapTaskLinkPort _tasks;
  final CloudSessionPort _session;
  final DateTime Function() _nowUtc;
  final String Function() _nextId;

  /// Creates the map for [taskId]; [rtl] is the text direction the new map is
  /// arranged for.
  Future<AppResult<MindMap>> createFromTask({
    required String ownerId,
    required String taskId,
    required bool rtl,
  }) async {
    Future<bool> current() async =>
        (await _session.obtainSyncContext()).valueOrNull?.accountId == ownerId;
    if (!await current()) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }
    final read = await _tasks.readLinkedTask(ownerId, taskId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final task = read.valueOrNull;
    if (task == null || !task.available || task.title == null) {
      return AppResult.failure(_failure(AppFailureCategory.notFound));
    }
    try {
      final now = _nowUtc().toUtc();
      final mapId = _nextId();
      final centralId = _nextId();
      final map = MindMap(
        ownerId: ownerId,
        id: mapId,
        title: task.title!,
        centralNodeId: centralId,
        revisionId: _nextId(),
        createdAt: now,
        updatedAt: now,
        settings: const MindMapSettings(stepsLinked: true),
      );
      final settings = map.settings;
      // The ideas keep the step order: siblings are ordered by creation time.
      final nodes = <MindMapNode>[
        MindMapNode(
          ownerId: ownerId,
          mapId: mapId,
          id: centralId,
          kind: MindMapNodeKind.central,
          title: task.title!,
          x: 0,
          y: 0,
          appearance: settings.defaultNode,
          taskId: taskId,
          revisionId: _nextId(),
          createdAt: now,
          updatedAt: now,
        ),
      ];
      final slots = <ParentSlot>[];
      // The steps come in tree order, so an idea's parent exists before it.
      final nodeOfStep = <String, String>{};
      for (final (index, step) in task.steps.indexed) {
        final at = now.add(Duration(microseconds: index + 1));
        final id = _nextId();
        nodeOfStep[step.id] = id;
        nodes.add(
          MindMapNode(
            ownerId: ownerId,
            mapId: mapId,
            id: id,
            kind: switch (step.kind) {
              MapLinkedStepKind.step => MindMapNodeKind.task,
              MapLinkedStepKind.group => MindMapNodeKind.branch,
              MapLinkedStepKind.note => MindMapNodeKind.note,
            },
            title: step.text,
            x: 0,
            y: 0,
            appearance: MapNodeAppearance(
              icon: settings.defaultNode.icon,
              shape: settings.defaultNode.shape,
              nodeSize: settings.defaultNode.nodeSize,
              textSize: settings.defaultNode.textSize,
            ),
            stepId: step.id,
            revisionId: _nextId(),
            createdAt: at,
            updatedAt: at,
          ),
        );
        slots.add(
          ParentSlot(
            ownerId: ownerId,
            mapId: mapId,
            childNodeId: id,
            parentNodeId: nodeOfStep[step.parentId] ?? centralId,
            appearance: settings.defaultConnection,
            revisionId: _nextId(),
            updatedAt: at,
          ),
        );
      }
      final positions = MapLayoutEngine.place(
        MapGraph(
          map: map,
          nodes: nodes,
          parentSlots: slots,
          sideLinks: const [],
        ),
        layout: settings.layout,
        spacing: settings.spacing,
        rtl: rtl,
      );
      final placed = [
        for (final node in nodes)
          positions[node.id] == null
              ? node
              : MindMapNode(
                  ownerId: node.ownerId,
                  mapId: node.mapId,
                  id: node.id,
                  kind: node.kind,
                  title: node.title,
                  x: positions[node.id]!.x,
                  y: positions[node.id]!.y,
                  appearance: node.appearance,
                  taskId: node.taskId,
                  stepId: node.stepId,
                  revisionId: node.revisionId,
                  createdAt: node.createdAt,
                  updatedAt: node.updatedAt,
                ),
      ];
      if (!await current()) {
        return AppResult.failure(_failure(AppFailureCategory.authorization));
      }
      final saved = await _repository.commit(
        MapWriteBatch(
          ownerId: ownerId,
          queuedAt: now,
          verifyOwner: current,
          maps: [
            MapChange(
              value: map,
              operationId: _nextId(),
              kind: ChangeKind.create,
            ),
          ],
          nodes: [
            for (final node in placed)
              MapChange(
                value: node,
                operationId: _nextId(),
                kind: ChangeKind.create,
              ),
          ],
          parentSlots: [
            for (final slot in slots)
              MapChange(
                value: slot,
                operationId: _nextId(),
                kind: ChangeKind.create,
              ),
          ],
        ),
      );
      return saved.failureOrNull == null
          ? AppResult.success(map)
          : AppResult.failure(saved.failureOrNull!);
    } on ArgumentError {
      return AppResult.failure(_failure(AppFailureCategory.validation));
    }
  }

  AppFailure _failure(AppFailureCategory category) => AppFailure.recoverable(
    category: category,
    messageKey: category == AppFailureCategory.authorization
        ? 'mind_maps.error.account'
        : 'mind_maps.error.task_link',
    occurredAt: _nowUtc().toUtc(),
  );

  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
