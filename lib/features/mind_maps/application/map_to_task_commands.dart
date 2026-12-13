import 'dart:math';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_graph_commands.dart';
import 'map_repository.dart';
import 'map_task_link_port.dart';

/// «حوّلها لمهمة»: turns a map into one Task (010, 2026-12-13). The central
/// idea is the Task's title. Every other idea becomes a step in a tree: an
/// idea that holds other work (a branch, or a task idea with ideas under it)
/// is a group, a task idea is a step to tick, and a note is a note on its
/// owner. The map and the Task are then linked both ways: the central idea
/// points at the Task, each converted idea at its step, and the map is marked
/// as sharing its steps.
///
/// An idea that is already linked to a Task is left alone and its ideas go up
/// to the nearest converted one.
final class MapToTaskCommands {
  MapToTaskCommands({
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

  /// Creates the Task for [mapId] and links the map to it; returns its id.
  Future<AppResult<String>> turnIntoTask({
    required String ownerId,
    required String mapId,
  }) async {
    Future<bool> current() async =>
        (await _session.obtainSyncContext()).valueOrNull?.accountId == ownerId;
    if (!await current()) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }
    final read = await _repository.readGraph(ownerId: ownerId, mapId: mapId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final graph = read.valueOrNull;
    if (graph == null || graph.map.isDeleted) {
      return AppResult.failure(_failure(AppFailureCategory.notFound));
    }
    final live = {
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    final central = live[graph.map.centralNodeId];
    if (central == null ||
        central.taskId != null ||
        graph.map.settings.stepsLinked) {
      return AppResult.failure(_failure(AppFailureCategory.validation));
    }

    final children = <String, List<MindMapNode>>{};
    final placed = <String>{};
    for (final slot in graph.parentSlots) {
      final child = live[slot.childNodeId];
      if (slot.isDeleted ||
          child == null ||
          !live.containsKey(slot.parentNodeId) ||
          !placed.add(slot.childNodeId)) {
        continue;
      }
      (children[slot.parentNodeId] ??= []).add(child);
    }
    for (final list in children.values) {
      list.sort((a, b) {
        final byTime = a.createdAt.compareTo(b.createdAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    }

    final drafts = <MapStepDraft>[];
    final stepOfNode = <String, String>{};
    void walk(String nodeId, String? parentStepId, Set<String> seen) {
      if (!seen.add(nodeId)) return;
      for (final child in children[nodeId] ?? const <MindMapNode>[]) {
        if (child.isLinked) {
          walk(child.id, parentStepId, seen);
          continue;
        }
        final below = children[child.id] ?? const <MindMapNode>[];
        final holdsWork = below.any(
          (grandchild) =>
              grandchild.kind != MindMapNodeKind.note ||
              (children[grandchild.id] ?? const []).isNotEmpty,
        );
        final kind = switch (child.kind) {
          MindMapNodeKind.task =>
            holdsWork ? MapLinkedStepKind.group : MapLinkedStepKind.step,
          MindMapNodeKind.note =>
            below.isEmpty ? MapLinkedStepKind.note : MapLinkedStepKind.group,
          _ => MapLinkedStepKind.group,
        };
        final id = _nextId();
        stepOfNode[child.id] = id;
        drafts.add(
          MapStepDraft(
            id: id,
            text: child.title,
            kind: kind,
            parentId: parentStepId,
          ),
        );
        walk(child.id, id, seen);
      }
    }

    walk(central.id, null, <String>{});
    final created = await _tasks.createTaskFromMap(
      ownerId,
      central.title,
      drafts,
    );
    final taskId = created.valueOrNull;
    if (taskId == null) {
      return AppResult.failure(created.failureOrNull!);
    }
    if (!await current()) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }

    DateTime after(DateTime previous) {
      final now = _nowUtc().toUtc();
      return now.isAfter(previous)
          ? now
          : previous.add(const Duration(microseconds: 1));
    }

    final oldMap = graph.map;
    final s = oldMap.settings;
    final edit = GraphEdit(
      ownerId: ownerId,
      mapId: mapId,
      maps: [
        GraphDelta(
          oldMap,
          copyMindMap(
            oldMap,
            revisionId: _nextId(),
            updatedAt: after(oldMap.updatedAt),
            settings: MindMapSettings(
              layout: s.layout,
              backgroundArgb: s.backgroundArgb,
              backgroundPattern: s.backgroundPattern,
              defaultNode: s.defaultNode,
              defaultConnection: s.defaultConnection,
              spacing: s.spacing,
              lineStyle: s.lineStyle,
              autoArrange: s.autoArrange,
              stepsLinked: true,
            ),
          ),
        ),
      ],
      nodes: [
        GraphDelta(
          central,
          copyMapNode(
            central,
            revisionId: _nextId(),
            updatedAt: after(central.updatedAt),
            taskId: taskId,
            stepId: null,
          ),
        ),
        for (final entry in stepOfNode.entries)
          GraphDelta(
            live[entry.key],
            copyMapNode(
              live[entry.key]!,
              revisionId: _nextId(),
              updatedAt: after(live[entry.key]!.updatedAt),
              taskId: null,
              stepId: entry.value,
            ),
          ),
      ],
    );
    final queuedAt = _nowUtc().toUtc();
    final saved = await _repository.commit(
      batchForGraphEdit(
        edit,
        queuedAt: queuedAt,
        nextId: _nextId,
        verifyOwner: current,
      ),
    );
    return saved.failureOrNull == null
        ? AppResult.success(taskId)
        : AppResult.failure(saved.failureOrNull!);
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
